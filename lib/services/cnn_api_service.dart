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
  // Votre IP actuelle: 192.168.11.140
  
  // URL du serveur - Votre IP actuelle: 192.168.11.140
  // Pour Web: Si vous testez depuis la même machine, utilisez localhost
  //           Sinon, utilisez l'IP 192.168.11.140
  // Pour Mobile/Desktop: Utilisez l'IP 192.168.11.140
  static const String baseUrl = 'http://192.168.11.140:5000';
  
  // Alternative: Use environment-based URL
  static String getBaseUrl() {
    // Pour l'instant, on utilise la même URL partout
    // Si vous testez sur Web depuis la même machine, changez en:
    // return kIsWeb ? 'http://localhost:5000' : baseUrl;
    return baseUrl;
  }

  /// Check if the server is running and healthy
  Future<Map<String, dynamic>> checkServerHealth() async {
    try {
      final response = await http.get(
        Uri.parse('${getBaseUrl()}/health'),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return json.decode(response.body);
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

  /// Predict image classification (for mobile/desktop)
  Future<Map<String, dynamic>> predict(File imageFile) async {
    try {
      // Create multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/classification'),
      );

      // Add image file
      request.files.add(
        await http.MultipartFile.fromPath(
          'image',
          imageFile.path,
        ),
      );

      // Send request
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      // Get response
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

  /// Predict image classification (for Web using bytes)
  Future<Map<String, dynamic>> predictBytes(Uint8List imageBytes) async {
    try {
      // Create multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/classification'),
      );

      // Add image bytes
      request.files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: 'image.jpg',
        ),
      );

      // Send request
      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 30),
      );

      // Get response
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

