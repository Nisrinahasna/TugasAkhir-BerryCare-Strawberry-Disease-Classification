import 'dart:convert';
import 'dart:io';
import 'dart:async';
import 'dart:typed_data';
import 'package:http/http.dart' as http;

class ApiService {
  static const String _baseUrl = 'http://4.195.16.233:8000';
  static const Duration _timeout = Duration(seconds: 30);

  static Future<Map<String, dynamic>> predictImage(Uint8List imageBytes) async {
    try {
      print("🌐 Sending image to API: $_baseUrl/predict");
      print("🔍 Image size: ${imageBytes.length} bytes");

      // Skip connectivity test untuk debug - langsung test prediksi
      print("🚀 Attempting direct prediction without connectivity test...");

      // Create multipart request
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/predict'),
      );

      // Add image file dengan content type
      request.files.add(
        http.MultipartFile.fromBytes(
          'file', // Coba ganti dari 'image' ke 'file'
          imageBytes,
          filename: 'strawberry.jpg',
          // contentType: MediaType('image', 'jpeg'), // Tambahkan jika perlu
        ),
      );

      request.headers.addAll({
        'Accept': 'application/json',
        'Content-Type': 'multipart/form-data',
      });

      print("📤 Sending prediction request to: ${request.url}");
      print("📤 Request files: ${request.files.length}");
      print("📤 Request headers: ${request.headers}");
      
      final streamedResponse = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamedResponse);

      print("📡 API Response status: ${response.statusCode}");
      print("📡 API Response headers: ${response.headers}");
      print("📡 API Response body: ${response.body}");

      if (response.statusCode == 200) {
        try {
          final Map<String, dynamic> data = json.decode(response.body);
          print("✅ Online prediction successful!");
          print("🎯 Raw API result: $data");
          return _processApiResponse(data);
        } catch (jsonError) {
          print("❌ JSON decode error: $jsonError");
          print("📝 Raw response body: ${response.body}");
          throw Exception('Invalid JSON response from API');
        }
      } else {
        print("❌ API returned error: ${response.statusCode}");
        print("📝 Error body: ${response.body}");
        throw Exception('API Error: ${response.statusCode} - ${response.body}');
      }
    } on SocketException catch (e) {
      print("❌ No internet connection: $e");
      throw Exception('No internet connection');
    } on TimeoutException catch (e) {
      print("❌ Request timeout: $e");
      throw Exception('Request timeout');
    } on http.ClientException catch (e) {
      print("❌ Network error: $e");
      throw Exception('Network error occurred');
    } catch (e) {
      print("❌ Unexpected error in API call: $e");
      print("📍 Error type: ${e.runtimeType}");
      throw Exception('Online prediction failed: $e');
    }
  }

  static Map<String, dynamic> _processApiResponse(Map<String, dynamic> apiData) {
    try {
      print("🔄 Processing API response: $apiData");

      // Handle different possible API response formats
      String label;
      double confidence;
      String message = '';

      // Check various possible field names
      if (apiData.containsKey('prediction')) {
        label = apiData['prediction']?.toString() ?? 'Unknown';
      } else if (apiData.containsKey('class')) {
        label = apiData['class']?.toString() ?? 'Unknown';
      } else if (apiData.containsKey('label')) {
        label = apiData['label']?.toString() ?? 'Unknown';
      } else {
        label = 'Unknown';
      }

      // Check confidence fields
      if (apiData.containsKey('confidence')) {
        var confValue = apiData['confidence'];
        if (confValue is num) {
          confidence = confValue.toDouble();
          // Jika confidence sudah dalam bentuk 0-1, jangan dibagi 100
          if (confidence > 1.0) {
            confidence = confidence / 100.0;
          }
        } else {
          confidence = 0.0;
        }
      } else if (apiData.containsKey('probability')) {
        var probValue = apiData['probability'];
        confidence = probValue is num ? probValue.toDouble() : 0.0;
      } else {
        confidence = 0.0;
      }

      // Get message if available
      if (apiData.containsKey('message')) {
        message = apiData['message']?.toString() ?? '';
      }

      print("🎯 Extracted - Label: $label, Confidence: $confidence, Message: $message");

      // Mapping untuk konsistensi nama
      Map<String, String> labelMapping = {
        'Angular Leafspot': 'Angular Leaf Spot',
        'Angular Leaf Spot': 'Angular Leaf Spot',
        'Blossom Blight': 'Blossom Blight',
        'Gray Mold': 'Gray Mold',
        'Calcium Deficiency': 'Calcium Deficiency',
        'Leaf Spot': 'Leaf Spot',
        'Powdery Mildew': 'Powdery Mildew',
        // Tambahan untuk kemungkinan nama lain dari API
        'angular_leaf_spot': 'Angular Leaf Spot',
        'blossom_blight': 'Blossom Blight',
        'gray_mold': 'Gray Mold',
        'calcium_deficiency': 'Calcium Deficiency',
        'leaf_spot': 'Leaf Spot',
        'powdery_mildew': 'Powdery Mildew',
      };

      String normalizedLabel = labelMapping[label] ?? label;
      print("🎯 Normalized label: $normalizedLabel (from: $label)");

      Map<String, double> allPredictions = {
        'Angular Leaf Spot': 0.0,
        'Blossom Blight': 0.0,
        'Gray Mold': 0.0,
        'Calcium Deficiency': 0.0,
        'Leaf Spot': 0.0,
        'Powdery Mildew': 0.0,
      };

      // Handle predictions array if available
      if (apiData.containsKey('predictions') && apiData['predictions'] is List) {
        List predictions = apiData['predictions'];
        print("🔍 Found predictions array: $predictions");
        
        for (var pred in predictions) {
          if (pred is Map) {
            String predLabel = labelMapping[pred['class'] ?? pred['label']] ?? pred['class'] ?? pred['label'];
            double predConf = (pred['confidence'] ?? pred['probability'] ?? 0.0).toDouble();
            if (predConf > 1.0) predConf = predConf / 100.0;
            
            if (allPredictions.containsKey(predLabel)) {
              allPredictions[predLabel] = predConf;
            }
          }
        }
      } else {
        // Set confidence for the main prediction
        if (allPredictions.containsKey(normalizedLabel)) {
          allPredictions[normalizedLabel] = confidence;
        }
      }

      final result = {
        'success': true,
        'prediction': normalizedLabel,
        'confidence': confidence,
        'all_predictions': allPredictions,
        'source': 'online',
        'timestamp': DateTime.now().toIso8601String(),
        'original_message': message,
        'original_response': apiData,
      };

      print("✅ Final processed result: $result");
      return result;
    } catch (e) {
      print("❌ Error processing API response: $e");
      throw Exception('Failed to process API response: $e');
    }
  }

  static Future<bool> testConnection() async {
    try {
      print("🔍 Testing API connection to: $_baseUrl");
      final response = await http.get(
        Uri.parse('$_baseUrl/'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 10));

      print("📡 Connection test result: ${response.statusCode}");
      print("📡 Connection test body: ${response.body}");
      return response.statusCode == 200;
    } catch (e) {
      print("❌ API connection test failed: $e");
      return false;
    }
  }
}
