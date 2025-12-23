import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../services/lstm_api_service.dart';

class StockPredictionScreen extends StatefulWidget {
  const StockPredictionScreen({super.key});

  @override
  State<StockPredictionScreen> createState() => _StockPredictionScreenState();
}

class _StockPredictionScreenState extends State<StockPredictionScreen> {
  final _apiService = LSTMApiService();
  
  bool _isLoading = false;
  bool _isConnected = false;
  Map<String, dynamic>? _predictionResult;
  String? _errorMessage;
  String? _selectedFileName;
  File? _selectedFile;
  Uint8List? _selectedFileBytes;

  @override
  void initState() {
    super.initState();
    _checkServerConnection();
  }

  Future<void> _checkServerConnection() async {
    final health = await _apiService.checkServerHealth();
    setState(() {
      _isConnected = health['lstm_loaded'] == true;
      if (!_isConnected) {
        _errorMessage = health['message'] ?? 'Le modèle LSTM n\'est pas chargé sur le serveur';
      }
    });
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx', 'xls'],
      );

      if (result != null) {
        setState(() {
          _selectedFileName = result.files.single.name;
          _errorMessage = null;
          _predictionResult = null;
        });

        if (kIsWeb) {
          // Pour Web, on utilise les bytes
          _selectedFileBytes = result.files.single.bytes;
          _selectedFile = null;
        } else {
          // Pour mobile/desktop, on utilise le fichier
          _selectedFile = File(result.files.single.path!);
          _selectedFileBytes = null;
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur lors de la sélection du fichier: $e';
      });
    }
  }

  Future<void> _predictStock() async {
    if (!_isConnected) {
      setState(() {
        _errorMessage = 'Le serveur LSTM n\'est pas connecté.';
      });
      return;
    }

    if ((!kIsWeb && _selectedFile == null) || (kIsWeb && _selectedFileBytes == null)) {
      setState(() {
        _errorMessage = 'Veuillez sélectionner un fichier Excel ou CSV d\'abord.';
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
        result = await _apiService.predictStockFromBytes(
          _selectedFileBytes!,
          _selectedFileName ?? 'data.csv',
        );
      } else {
        result = await _apiService.predictStockFromFile(_selectedFile!);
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prédiction de Stocks (LSTM)'),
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
                      child: Text(
                        _isConnected
                            ? 'Modèle LSTM connecté'
                            : 'Modèle LSTM déconnecté',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: _isConnected ? Colors.green : Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Instructions
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline, color: colorScheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          'Instructions',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Sélectionnez un fichier Excel (.xlsx, .xls) ou CSV contenant les données historiques de prix.\n\n'
                      'Le modèle LSTM utilisera les 60 derniers jours pour prédire les prix des 60 prochains jours.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // File Selection
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Sélectionner un fichier',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_selectedFileName != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.insert_drive_file, color: colorScheme.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _selectedFileName!,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () {
                                setState(() {
                                  _selectedFileName = null;
                                  _selectedFile = null;
                                  _selectedFileBytes = null;
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    OutlinedButton.icon(
                      onPressed: _pickFile,
                      icon: const Icon(Icons.upload_file),
                      label: Text(_selectedFileName == null
                          ? 'Choisir un fichier (CSV/Excel)'
                          : 'Changer de fichier'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Predict button
            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _isLoading ? null : _predictStock,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.trending_up),
                label: Text(
                  _isLoading ? 'Prédiction en cours...' : 'Prédire les 60 prochains jours',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),

            // Results
            if (_predictionResult != null) ...[
              const SizedBox(height: 24),
              Card(
                color: colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.trending_up,
                            size: 32,
                            color: colorScheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Prédictions (60 jours)',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (_predictionResult!['historical_data'] != null) ...[
                        Text(
                          'Données historiques (60 derniers jours)',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 100,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ...((_predictionResult!['historical_data']['last_60_days'] as List)
                                    .map((value) => Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
                                          child: Chip(
                                            label: Text(value.toStringAsFixed(2)),
                                            labelStyle: const TextStyle(fontSize: 10),
                                          ),
                                        ))),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        'Prédictions (60 prochains jours)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 200,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ...((_predictionResult!['predictions']['next_60_days'] as List)
                                  .map((value) => Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        child: Chip(
                                          label: Text(value.toStringAsFixed(2)),
                                          backgroundColor: colorScheme.primaryContainer,
                                          labelStyle: TextStyle(
                                            fontSize: 10,
                                            color: colorScheme.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ))),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Graphique simple avec des barres
                      Text(
                        'Graphique des prédictions',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        height: 200,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: CustomPaint(
                          painter: _PredictionChartPainter(
                            predictions: (_predictionResult!['predictions']['next_60_days'] as List)
                                .map<double>((e) => (e as num).toDouble())
                                .toList(),
                            color: colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Error message
            if (_errorMessage != null) ...[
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
          ],
        ),
      ),
    );
  }
}

// Simple chart painter for predictions
class _PredictionChartPainter extends CustomPainter {
  final List<double> predictions;
  final Color color;

  _PredictionChartPainter({
    required this.predictions,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (predictions.isEmpty) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final fillPaint = Paint()
      ..color = color.withOpacity(0.2)
      ..style = PaintingStyle.fill;

    final minValue = predictions.reduce((a, b) => a < b ? a : b);
    final maxValue = predictions.reduce((a, b) => a > b ? a : b);
    final range = maxValue - minValue;
    final scaleY = range > 0 ? (size.height - 40) / range : 1.0;
    final stepX = size.width / (predictions.length - 1);

    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < predictions.length; i++) {
      final x = i * stepX;
      final y = size.height - 20 - ((predictions[i] - minValue) * scaleY);
      
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height - 20);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo((predictions.length - 1) * stepX, size.height - 20);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
