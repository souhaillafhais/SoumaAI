import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/lstm_api_service.dart';

class StockPredictionScreen extends StatefulWidget {
  const StockPredictionScreen({super.key});

  @override
  State<StockPredictionScreen> createState() => _StockPredictionScreenState();
}

class _StockPredictionScreenState extends State<StockPredictionScreen> {
  final _apiService = LSTMApiService();
  final _formKey = GlobalKey<FormState>();
  final List<TextEditingController> _controllers = [];
  final _unitController = TextEditingController(text: 'units');
  
  bool _isLoading = false;
  bool _isConnected = false;
  Map<String, dynamic>? _predictionResult;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _addInputField();
    _checkServerConnection();
  }

  @override
  void dispose() {
    for (var controller in _controllers) {
      controller.dispose();
    }
    _unitController.dispose();
    super.dispose();
  }

  Future<void> _checkServerConnection() async {
    final health = await _apiService.checkServerHealth();
    setState(() {
      _isConnected = health['lstm_loaded'] == true;
      if (!_isConnected) {
        _errorMessage = health['message'] ?? 'LSTM model not loaded on server';
      }
    });
  }

  void _addInputField() {
    setState(() {
      _controllers.add(TextEditingController());
    });
  }

  void _removeInputField(int index) {
    if (_controllers.length > 1) {
      setState(() {
        _controllers[index].dispose();
        _controllers.removeAt(index);
      });
    }
  }

  Future<void> _predictStock() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isConnected) {
      setState(() {
        _errorMessage = 'Le serveur LSTM n\'est pas connecté.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _predictionResult = null;
    });

    try {
      final sequence = _controllers
          .map((c) => double.tryParse(c.text) ?? 0.0)
          .toList();

      final result = await _apiService.predictStock(
        sequence: sequence,
        unit: _unitController.text.trim(),
      );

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

  String? _validateNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Valeur requise';
    }
    if (double.tryParse(value) == null) {
      return 'Nombre invalide';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Prédiction de Stocks'),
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
        child: Form(
          key: _formKey,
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
                        'Entrez les valeurs historiques de stock (séquences temporelles). '
                        'Le modèle LSTM utilisera ces données pour prédire la prochaine valeur.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Unit input
              TextFormField(
                controller: _unitController,
                decoration: const InputDecoration(
                  labelText: 'Unité (ex: kg, units, etc.)',
                  prefixIcon: Icon(Icons.straighten),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),

              // Sequence inputs
              Text(
                'Séquence historique',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              ...List.generate(_controllers.length, (index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _controllers[index],
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d*')),
                          ],
                          decoration: InputDecoration(
                            labelText: 'Valeur ${index + 1}',
                            prefixIcon: const Icon(Icons.numbers),
                            border: const OutlineInputBorder(),
                            suffixText: _unitController.text.trim().isNotEmpty
                                ? _unitController.text.trim()
                                : null,
                          ),
                          validator: _validateNumber,
                        ),
                      ),
                      if (_controllers.length > 1)
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _removeInputField(index),
                          color: Colors.red,
                        ),
                    ],
                  ),
                );
              }),

              // Add field button
              OutlinedButton.icon(
                onPressed: _addInputField,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter une valeur'),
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
                    _isLoading ? 'Prédiction en cours...' : 'Prédire le stock',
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
                      children: [
                        Icon(
                          Icons.trending_up,
                          size: 48,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Prédiction',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (_predictionResult!['prediction'] != null)
                          Text(
                            '${_predictionResult!['prediction']['value'].toStringAsFixed(2)} ${_predictionResult!['prediction']['unit']}',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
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
      ),
    );
  }
}

