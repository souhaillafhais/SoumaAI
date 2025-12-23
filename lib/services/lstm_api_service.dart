import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'dart:convert';

class LSTMApiService {
  // Nouvelle IP: 192.168.56.1
  static const String baseUrl = 'http://192.168.56.1:5000';
  
  static String getBaseUrl() {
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
        'message': 'Impossible de se connecter au serveur: $e',
      };
    }
  }

  /// Predict stock using LSTM model (backward compatibility)
  Future<Map<String, dynamic>> predictStock({
    required List<double> sequence,
    String unit = 'units',
  }) async {
    try {
      final response = await http.post(
        Uri.parse('${getBaseUrl()}/predict/stock'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'sequence': sequence,
          'unit': unit,
        }),
      ).timeout(const Duration(seconds: 30));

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

  /// Predict next 60 days from Excel/CSV file (last 60 days)
  Future<Map<String, dynamic>> predictStockFromFile(File file) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/stock/file'),
      );

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          file.path,
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 60),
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

  /// Predict next 60 days from file bytes (for Web)
  Future<Map<String, dynamic>> predictStockFromBytes(
    Uint8List fileBytes,
    String filename,
  ) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${getBaseUrl()}/predict/stock/file'),
      );

      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          fileBytes,
          filename: filename,
        ),
      );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 60),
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

