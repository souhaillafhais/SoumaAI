import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'dart:convert';

class CNNApiService {
  // Base URL - Change this to your server IP
  // For Android Emulator: http://10.0.2.2:5000
  // For iOS Simulator: http://localhost:5000
  // For Physical Device: http://[YOUR_COMPUTER_IP]:5000
  // For Web: http://localhost:5000 (si même machine) ou http://[YOUR_IP]:5000
  // Votre IP: 192.168.56.1
  
  // URL du serveur - Votre IP actuelle: 192.168.56.1
  // Pour Web: Si vous testez depuis la même machine, utilisez localhost
  //           Sinon, utilisez l'IP 192.168.56.1
  // Pour Mobile/Desktop: Utilisez l'IP 192.168.56.1
  static const String baseUrl = 'http://192.168.56.1:5000';
  
  // Alternative: Use environment-based URL
  static String getBaseUrl() {
    // Pour Web depuis la même machine, utilisez localhost, sinon l'IP
    if (kIsWeb) {
      // Si vous testez depuis la même machine que le serveur, utilisez localhost
      // Sinon, utilisez l'IP du serveur
      return 'http://192.168.56.1:5000';
    }
    return baseUrl;
  }

  /// Check if the server is running and healthy
  Future<Map<String, dynamic>> checkServerHealth() async {
    try {
      final response = await http.get(
        Uri.parse('${getBaseUrl()}/health'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        final status = body['status'] == 'healthy';
        // Compatibilité avec models_api.py (keras_loaded/ann_loaded/lstm_loaded) et cnn.py (model_loaded)
        final modelLoaded = body['model_loaded'] == true ||
            body['keras_loaded'] == true ||
            body['ann_loaded'] == true ||
            body['lstm_loaded'] == true;

        return {
          'status': status ? 'healthy' : 'error',
          'model_loaded': modelLoaded,
          'keras_loaded': body['keras_loaded'] ?? false,
          'ann_loaded': body['ann_loaded'] ?? false,
          'lstm_loaded': body['lstm_loaded'] ?? false,
          'message': body['message'] ?? 'OK',
        };
      } else {
        return {
          'status': 'error',
          'message': 'Server returned status ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'status': 'error',
        'message': 'Impossible de se connecter au serveur: $e\nURL utilisée: ${getBaseUrl()}/health',
      };
    }
  }

  /// Get available classification classes
  Future<Map<String, dynamic>> getClasses() async {
    try {
      final response = await http.get(
        Uri.parse('${getBaseUrl()}/classes'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return {
          'error': 'Failed to get classes',
          'message': 'Server returned status ${response.statusCode}',
        };
      }
    } catch (e) {
      return {
        'error': 'Connection error',
        'message': 'Cannot connect to server: $e',
      };
    }
  }

  /// Predict image classification using Keras CNN model (for mobile/desktop)
  Future<Map<String, dynamic>> predictKeras(File imageFile) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/keras'),
      );

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorBody = json.decode(response.body);
        return {
          'error': 'Prediction failed',
          'message': errorBody['message'] ?? 'Unknown error',
        };
      }
    } catch (e) {
      return {
        'error': 'Connection error',
        'message': 'Cannot connect to server: $e',
      };
    }
  }

  /// Predict image classification using Keras CNN model (for Web using bytes)
  Future<Map<String, dynamic>> predictKerasBytes(Uint8List imageBytes) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/keras'),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: 'image.jpg',
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorBody = json.decode(response.body);
        return {
          'error': 'Prediction failed',
          'message': errorBody['message'] ?? 'Unknown error',
        };
      }
    } catch (e) {
      return {
        'error': 'Connection error',
        'message': 'Cannot connect to server: $e',
      };
    }
  }

  /// Predict image classification using ANN TFLite model (for mobile/desktop)
  Future<Map<String, dynamic>> predictAnn(File imageFile) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/ann'),
      );

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorBody = json.decode(response.body);
        return {
          'error': 'Prediction failed',
          'message': errorBody['message'] ?? 'Unknown error',
        };
      }
    } catch (e) {
      return {
        'error': 'Connection error',
        'message': 'Cannot connect to server: $e',
      };
    }
  }

  /// Predict image classification using ANN TFLite model (for Web using bytes)
  Future<Map<String, dynamic>> predictAnnBytes(Uint8List imageBytes) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/ann'),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: 'image.jpg',
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorBody = json.decode(response.body);
        return {
          'error': 'Prediction failed',
          'message': errorBody['message'] ?? 'Unknown error',
        };
      }
    } catch (e) {
      return {
        'error': 'Connection error',
        'message': 'Cannot connect to server: $e',
      };
    }
  }

  /// Predict image classification (for mobile/desktop) - backward compatibility
  Future<Map<String, dynamic>> predict(File imageFile) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/classification'),
      );

      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorBody = json.decode(response.body);
        return {
          'error': 'Prediction failed',
          'message': errorBody['message'] ?? 'Unknown error',
        };
      }
    } catch (e) {
      return {
        'error': 'Connection error',
        'message': 'Cannot connect to server: $e',
      };
    }
  }

  /// Predict image classification (for Web using bytes) - backward compatibility
  Future<Map<String, dynamic>> predictBytes(Uint8List imageBytes) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/classification'),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: 'image.jpg',
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        final errorBody = json.decode(response.body);
        return {
          'error': 'Prediction failed',
          'message': errorBody['message'] ?? 'Unknown error',
        };
      }
    } catch (e) {
      return {
        'error': 'Connection error',
        'message': 'Cannot connect to server: $e',
      };
    }
  }
}

