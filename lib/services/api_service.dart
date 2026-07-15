import 'dart:io';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import 'package:mobileapp/models/health_analysis.dart';
import 'package:mobileapp/config/constants.dart';
import 'dart:convert';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as path;
import 'package:flutter/foundation.dart';
import 'package:retry/retry.dart';
import 'package:mobileapp/services/auth_service.dart';  // Add this import

class ApiService {
  final String baseUrl;
  final http.Client client;
  final AuthService _authService;  // Add this field
  
  // Retry configuration
  static const RetryOptions _retryOptions = RetryOptions(
    maxAttempts: 3,
    maxDelay: Duration(seconds: 10),
  );

  ApiService({String? baseUrl, http.Client? client, AuthService? authService})
      : baseUrl = baseUrl ?? API_BASE_URL,  // Use the top-level constant
        client = client ?? http.Client(),
        _authService = authService ?? AuthService.instance;  // Initialize auth service

  /// Recursively sanitizes a JSON value, logging its path.
  dynamic _sanitizeValue(dynamic value, {String path = 'root'}) {
    if (value is String) {
      try {
        final decoded = json.decode(value);
        debugPrint('[$path] Decoded string to ${decoded.runtimeType}. Sanitizing recursively...');
        return _sanitizeValue(decoded, path: path);
      } catch (e) {
        // Not a JSON string, which is fine. Return as is.
        return value;
      }
    } else if (value is Map) {
      // If it's a map, sanitize each of its values.
      return value.map((key, v) {
        final newPath = path.isEmpty ? key.toString() : '$path.$key';
        return MapEntry(key.toString(), _sanitizeValue(v, path: newPath));
      });
    } else if (value is List) {
      // If it's a list, sanitize each of its elements.
      int i = 0;
      return value.map((item) {
        final newPath = '$path[${i++}]';
        return _sanitizeValue(item, path: newPath);
      }).toList();
    }
    // For any other type (int, double, bool, null), return it directly.
    return value;
  }

  Future<HealthAnalysis> analyzeImages(List<File> images) async {
    if (images.isEmpty || images.length > 2) {
      throw Exception('At least one image is required, maximum two images allowed');
    }

    debugPrint('Processing ${images.length} images');
    
    // Get the current user's ID
    final userId = _authService.currentUserId;
    if (userId == null) {
      throw Exception('User must be logged in to analyze images');
    }
    
    // Retry the API call with exponential backoff
    if (images.length == 1) {
      // Single image - could be ingredients only or nutrition only
      return await _retryOptions.retry(
        () => _performSingleImageApiCall(userId, images[0]),
        retryIf: (e) => _shouldRetry(e),
        onRetry: (e) => debugPrint('Retrying single image API call due to error: $e'),
      );
    } else {
      // Two images - ingredients and nutrition
      return await _retryOptions.retry(
        () => _performDualImageApiCall(userId, images[0], images[1]),
        retryIf: (e) => _shouldRetry(e),
        onRetry: (e) => debugPrint('Retrying dual image API call due to error: $e'),
      );
    }
  }

  /// Prepare images for API call (compression and base64 encoding)
  Future<List<String>> _prepareImages(List<File> images) async {
      final List<String> base64Images = [];
      final tempDir = await getTemporaryDirectory();
      
      for (final imageFile in images) {
      debugPrint('Processing image: ${imageFile.path}');
      debugPrint('Image exists: ${await imageFile.exists()}');
      debugPrint('Image size: ${await imageFile.length()} bytes');
      
        // Create a temporary file for the compressed image
        final String tempPath = path.join(tempDir.path, '${DateTime.now().millisecondsSinceEpoch}.jpg');
      debugPrint('Temp path for compression: $tempPath');
        
        // Compress the image
        final compressedImageFile = await FlutterImageCompress.compressAndGetFile(
          imageFile.absolute.path,
          tempPath,
          quality: 85,
          minWidth: 1024,
          minHeight: 1024,
        );
        
        if (compressedImageFile != null) {
        debugPrint('Image compressed successfully');
          final compressedBytes = await compressedImageFile.readAsBytes();
        debugPrint('Compressed size: ${compressedBytes.length} bytes');
          base64Images.add('data:image/jpeg;base64,${base64Encode(compressedBytes)}');
          
          // Convert XFile to File and delete it safely
          final fileToDelete = File(compressedImageFile.path);
          if (await fileToDelete.exists()) {
            await fileToDelete.delete();
            debugPrint('Deleted temporary compressed file: ${fileToDelete.path}');
          }
        } else {
        debugPrint('Compression failed, using original image');
          // Fallback to original image if compression fails
          final imageBytes = await imageFile.readAsBytes();
        debugPrint('Original size: ${imageBytes.length} bytes');
          base64Images.add('data:image/jpeg;base64,${base64Encode(imageBytes)}');
        }
      }
    
    return base64Images;
  }

  /// Perform API call with single image (ingredients only or nutrition only)
  Future<HealthAnalysis> _performSingleImageApiCall(String userId, File image) async {
    debugPrint('Preparing single image multipart request');
    final uri = Uri.parse('$baseUrl/analyze');

    // Create multipart request
    final request = http.MultipartRequest('POST', uri);

    // Add the user ID as a form field
    request.fields['user_id'] = userId;

    // Add the single image as ingredients_image (the API will handle it appropriately)
    request.files.add(
      await http.MultipartFile.fromPath(
        'ingredients_image',
        image.path,
        filename: 'image.jpg'
      )
    );

    // Don't add nutrition_facts_image - it will be null/optional

    debugPrint('Sending single image multipart request to: $uri');
    debugPrint('User ID: $userId');
    debugPrint('Image path: ${image.path}');

    try {
      // Send the request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('Single Image API Response Status Code: ${response.statusCode}');
      debugPrint('Single Image API Response Body (first 500 chars): ${response.body.substring(0, math.min(500, response.body.length))}');

      // Check for HTTP errors that should trigger retry
      if (response.statusCode >= 500 && response.statusCode < 600) {
        throw HttpException('Server error: ${response.statusCode}', uri: uri);
      }
      
      if (response.statusCode == 502 || response.statusCode == 503 || response.statusCode == 504) {
        throw HttpException('Service unavailable: ${response.statusCode}', uri: uri);
      }

      if (response.statusCode != 200) {
        throw HttpException('Request failed: ${response.statusCode}', uri: uri);
      }

      // Parse and validate the response
      final responseData = json.decode(response.body);
      
      if (responseData is Map<String, dynamic>) {
        debugPrint('Found valid single image response structure. Starting sanitization...');
        final sanitizedData = _sanitizeValue(responseData) as Map<String, dynamic>;
        return HealthAnalysis.fromJson(sanitizedData);
      } else {
        throw Exception('Invalid response format from server');
      }

    } catch (e) {
      debugPrint('Error during single image multipart request: $e');
      rethrow;
    }
  }

  /// Perform API call with dual images (ingredients and nutrition)
  Future<HealthAnalysis> _performDualImageApiCall(String userId, File ingredientsImage, File nutritionImage) async {
    debugPrint('Preparing dual image multipart request');
    final uri = Uri.parse('$baseUrl/analyze');

    // Create multipart request
    final request = http.MultipartRequest('POST', uri);

    // Add the user ID as a form field
    request.fields['user_id'] = userId;

    // Add both images as files
    request.files.add(
      await http.MultipartFile.fromPath(
        'ingredients_image',
        ingredientsImage.path,
        filename: 'ingredients.jpg'
      )
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        'nutrition_facts_image',
        nutritionImage.path,
        filename: 'nutrition.jpg'
      )
    );

    debugPrint('Sending dual image multipart request to: $uri');
    debugPrint('User ID: $userId');
    debugPrint('Ingredients image path: ${ingredientsImage.path}');
    debugPrint('Nutrition image path: ${nutritionImage.path}');

    try {
      // Send the request
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      debugPrint('Dual Image API Response Status Code: ${response.statusCode}');
      debugPrint('Dual Image API Response Body (first 500 chars): ${response.body.substring(0, math.min(500, response.body.length))}');

      // Check for HTTP errors that should trigger retry
      if (response.statusCode >= 500 && response.statusCode < 600) {
        throw HttpException('Server error: ${response.statusCode}', uri: uri);
      }
      
      if (response.statusCode == 502 || response.statusCode == 503 || response.statusCode == 504) {
        throw HttpException('Service unavailable: ${response.statusCode}', uri: uri);
      }

      if (response.statusCode != 200) {
        throw HttpException('Request failed: ${response.statusCode}', uri: uri);
      }

      // Parse and validate the response
      final responseData = json.decode(response.body);
      
      if (responseData is Map<String, dynamic>) {
        debugPrint('Found valid dual image response structure. Starting sanitization...');
        final sanitizedData = _sanitizeValue(responseData) as Map<String, dynamic>;
        return HealthAnalysis.fromJson(sanitizedData);
      } else {
        throw Exception('Invalid response format from server');
      }

    } catch (e) {
      debugPrint('Error during dual image multipart request: $e');
      rethrow;
    }
  }

  /// Determine if an error should trigger a retry
  bool _shouldRetry(Exception e) {
    // Retry on network-related errors
    if (e is SocketException) {
      debugPrint('Network error detected, will retry: ${e.message}');
      return true;
    }
    
    // Retry on HTTP errors that indicate temporary issues
    if (e is HttpException) {
      final statusCode = e.message.contains('502') || 
                        e.message.contains('503') || 
                        e.message.contains('504') ||
                        e.message.contains('500');
      if (statusCode) {
        debugPrint('HTTP server error detected, will retry: ${e.message}');
        return true;
      }
    }
    
    // Retry on timeout errors
    if (e.toString().toLowerCase().contains('timeout')) {
      debugPrint('Timeout error detected, will retry: $e');
      return true;
    }
    
    // Don't retry on client errors (4xx) or parsing errors
    debugPrint('Non-retryable error detected: $e');
    return false;
  }

  Future<bool> testConnection() async {
    try {
      return await _retryOptions.retry(
        () async {
      var uri = Uri.parse('$baseUrl/health');
      var response = await client.get(uri);
          if (response.statusCode != 200) {
            throw HttpException('Health check failed: ${response.statusCode}', uri: uri);
          }
          return true;
        },
        retryIf: (e) => _shouldRetry(e),
        onRetry: (e) => debugPrint('Retrying health check due to error: $e'),
      );
    } catch (e) {
      debugPrint('Health check failed after retries: $e');
      return false;
    }
  }

  void dispose() {
    client.close();
  }
} 