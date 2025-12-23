import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cnn_api_service.dart';

class CNNScannerPage extends StatefulWidget {
  const CNNScannerPage({super.key});

  @override
  State<CNNScannerPage> createState() => _CNNScannerPageState();
}

class _CNNScannerPageState extends State<CNNScannerPage> {
  final _apiService = CNNApiService();
  final _imagePicker = ImagePicker();
  
  File? _selectedImage;
  Uint8List? _selectedImageBytes; // Pour Flutter Web
  bool _isLoading = false;
  bool _isConnected = false;
  Map<String, dynamic>? _predictionResult;
  String? _errorMessage;
  List<String>? _availableClasses;

  @override
  void initState() {
    super.initState();
    _checkServerConnection();
    _loadClasses();
  }

  Future<void> _checkServerConnection() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final health = await _apiService.checkServerHealth();
    
    setState(() {
      _isLoading = false;
      // Le serveur est connecté s'il répond (status == 'healthy')
      final serverConnected = health['status'] == 'healthy';
      // Le modèle ANN est chargé
      final modelLoaded = health['ann_loaded'] == true;
      
      _isConnected = serverConnected && modelLoaded;
      
      if (!serverConnected) {
        // Serveur non accessible
        _errorMessage = health['message'] ?? 'Impossible de se connecter au serveur. Vérifiez que le backend est démarré.';
      } else if (!modelLoaded) {
        // Serveur accessible mais modèle non chargé
        _errorMessage = 'Le modèle ANN TFLite n\'est pas chargé. Vérifiez que ann.tflite est dans backend/models/';
      }
    });
  }

  Future<void> _loadClasses() async {
    final classesData = await _apiService.getClasses();
    if (classesData['classes'] != null) {
      setState(() {
        _availableClasses = List<String>.from(classesData['classes']);
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (image != null) {
        setState(() {
          if (kIsWeb) {
            // Pour Web, on stocke les bytes
            _selectedImageBytes = null;
            _selectedImage = null;
          } else {
            // Pour mobile/desktop, on utilise File
            _selectedImage = File(image.path);
            _selectedImageBytes = null;
          }
          _predictionResult = null;
          _errorMessage = null;
        });

        // Charger les bytes pour Web
        if (kIsWeb) {
          final bytes = await image.readAsBytes();
          setState(() {
            _selectedImageBytes = bytes;
          });
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error picking image: $e';
      });
    }
  }

  Future<void> _predictImage() async {
    if (kIsWeb && _selectedImageBytes == null) {
      setState(() {
        _errorMessage = 'Veuillez sélectionner une image d\'abord';
      });
      return;
    }
    
    if (!kIsWeb && _selectedImage == null) {
      setState(() {
        _errorMessage = 'Veuillez sélectionner une image d\'abord';
      });
      return;
    }

    if (!_isConnected) {
      setState(() {
        _errorMessage = 'Le serveur n\'est pas connecté. Vérifiez la connexion.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _predictionResult = null;
    });

    try {
      Map<String, dynamic> result;
      
      if (kIsWeb) {
        result = await _apiService.predictAnnBytes(_selectedImageBytes!);
      } else {
        result = await _apiService.predictAnn(_selectedImage!);
      }
      
      setState(() {
        _isLoading = false;
        if (result['error'] != null) {
          _errorMessage = result['message'] ?? 'Échec de la prédiction';
        } else {
          _predictionResult = result;
        }
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Erreur lors de la prédiction: $e';
      });
    }
  }

  void _showImageSourceDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choisir depuis la galerie'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Prendre une photo'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.cancel),
              title: const Text('Annuler'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Classification ANN (TFLite)'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _checkServerConnection,
            tooltip: 'Vérifier la connexion',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Connection Status
            Card(
              color: _isConnected ? Colors.green.shade50 : Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      _isConnected ? Icons.check_circle : Icons.error,
                      color: _isConnected ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isConnected
                                ? 'Serveur connecté (ANN TFLite)'
                                : 'Serveur déconnecté',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _isConnected ? Colors.green : Colors.red,
                            ),
                          ),
                          if (!_isConnected && _errorMessage != null)
                            Text(
                              _errorMessage!,
                              style: const TextStyle(fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Image Selection
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Sélectionner une image',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    if ((!kIsWeb && _selectedImage != null) || (kIsWeb && _selectedImageBytes != null)) ...[
                      Container(
                        height: 200,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: kIsWeb
                              ? Image.memory(
                                  _selectedImageBytes!,
                                  fit: BoxFit.cover,
                                )
                              : Image.file(
                                  _selectedImage!,
                                  fit: BoxFit.cover,
                                ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _showImageSourceDialog,
                            icon: const Icon(Icons.image),
                            label: const Text('Choisir une image'),
                          ),
                        ),
                        if ((!kIsWeb && _selectedImage != null) || (kIsWeb && _selectedImageBytes != null)) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _isLoading ? null : _predictImage,
                              icon: _isLoading
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.search),
                              label: const Text('Classifier'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Prediction Results
            if (_predictionResult != null) ...[
              const SizedBox(height: 16),
              Card(
                color: colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Résultat de la classification',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 16),
                      if (_predictionResult!['prediction'] != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.check_circle, color: Colors.white),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _predictionResult!['prediction']['class'],
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      'Confiance: ${(_predictionResult!['prediction']['confidence'] * 100).toStringAsFixed(1)}%',
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (_predictionResult!['top_3'] != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          'Top 3 prédictions:',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        ...(_predictionResult!['top_3'] as List).map((pred) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(pred['class']),
                                ),
                                Text(
                                  '${(pred['confidence'] * 100).toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                ),
              ),
            ],

            // Error Message
            if (_errorMessage != null && _predictionResult == null) ...[
              const SizedBox(height: 16),
              Card(
                color: Colors.red.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Icon(Icons.error, color: Colors.red),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Available Classes Info
            if (_availableClasses != null) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Classes disponibles (${_availableClasses!.length})',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _availableClasses!.take(10).map((className) {
                          return Chip(
                            label: Text(className),
                            labelStyle: const TextStyle(fontSize: 12),
                          );
                        }).toList(),
                      ),
                      if (_availableClasses!.length > 10)
                        Text(
                          '... et ${_availableClasses!.length - 10} autres',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

