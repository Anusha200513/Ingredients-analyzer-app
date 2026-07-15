import 'package:flutter/foundation.dart';

class ApiConfig {
  // Environment modes
  static const String _mockMode = 'mock';
  static const String _developmentMode = 'development';
  static const String _productionMode = 'production';
  
  // Current mode - can be overridden for testing
  static String _currentMode = _getDefaultMode();
  
  // Base URL for all environments
  static const String _baseUrl = 'http://192.168.1.104:8000';  // Updated to use FastAPI port
  
  // API Base URLs for different environments
  static const String _developmentBaseUrl = 'http://192.168.1.104:8000';  // Local FastAPI development server
  static const String _productionBaseUrl = 'https://api.ingredientsanalyzer.com';
  static const String _mockBaseUrl = 'http://localhost:8000';  // Updated mock URL to match FastAPI port
  
  // Fallback URLs for development
  static List<String> get _developmentFallbackUrls => [
    _developmentBaseUrl,
    'http://10.0.2.2:8000',      // Android emulator localhost
    'http://127.0.0.1:8000',     // Local loopback
    'http://localhost:8000',     // Local hostname
  ];
  
  // API endpoints
  static const String analyzeEndpoint = '/analyze';  // Updated to match FastAPI endpoint
  static const String healthCheckEndpoint = '/';     // Updated to match FastAPI root endpoint
  
  // Image constraints
  static const int maxImageSize = 10 * 1024 * 1024; // 10MB
  static const List<String> supportedFormats = ['jpg', 'jpeg', 'png'];
  static const int maxImageWidth = 1024;
  static const int maxImageHeight = 1024;
  static const int imageQuality = 85;
  
  // API timeouts
  static const Duration connectTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(minutes: 5); // 5 minutes for AI processing
  static const Duration sendTimeout = Duration(minutes: 2); // 2 minutes for image upload
  
  // Mock service settings
  static const Duration mockAnalysisDelay = Duration(seconds: 3);
  
  /// Get the current environment mode
  static String get currentMode => _currentMode;
  
  /// Check if app is running in mock mode
  static bool get isMockMode => _currentMode == _mockMode;
  
  /// Check if app is running in development mode
  static bool get isDevelopmentMode => _currentMode == _developmentMode;
  
  /// Check if app is running in production mode
  static bool get isProductionMode => _currentMode == _productionMode;
  
  /// Get the base URL for the current environment
  static String get baseUrl {
    switch (_currentMode) {
      case _productionMode:
        return _productionBaseUrl;
      case _developmentMode:
        return _developmentBaseUrl; // Points to local FastAPI server
      case _mockMode:
      default:
        return _mockBaseUrl;
    }
  }
  
  /// Get fallback URLs for the current environment
  static List<String> get fallbackUrls {
    switch (_currentMode) {
      case _developmentMode:
        return _developmentFallbackUrls;
      case _productionMode:
        return [
          'http://192.168.1.104:8000', // Updated to use FastAPI port
          'http://10.0.2.2:8000',      // Android emulator fallback
          'http://127.0.0.1:8000',     // iOS simulator fallback
          'http://localhost:8000',     // Direct localhost fallback
        ];
      case _mockMode:
      default:
        return [_mockBaseUrl];
    }
  }
  
  /// Get the full analyze URL
  static String get analyzeUrl => '$baseUrl$analyzeEndpoint';
  
  /// Get the full health check URL
  static String get healthCheckUrl => '$baseUrl$healthCheckEndpoint';
  
  /// Force set the environment mode (useful for testing)
  static void setMode(String mode) {
    if ([_mockMode, _developmentMode, _productionMode].contains(mode)) {
      _currentMode = mode;
    } else {
      throw ArgumentError('Invalid mode: $mode. Use mock, development, or production.');
    }
  }
  
  /// Enable mock mode (for demo/offline use)
  static void enableMockMode() => setMode(_mockMode);
  
  /// Enable development mode (for local testing)
  static void enableDevelopmentMode() => setMode(_developmentMode);
  
  /// Enable production mode (for live app)
  static void enableProductionMode() => setMode(_productionMode);
  
  /// Reset to default mode based on build configuration
  static void resetToDefaultMode() {
    _currentMode = _getDefaultMode();
  }
  
  /// Determine default mode based on build configuration
  static String _getDefaultMode() {
    // Use development mode to connect to local FastAPI backend
    return _developmentMode;
  }
  
  /// Get configuration summary for debugging
  static Map<String, dynamic> getConfigSummary() {
    return {
      'currentMode': _currentMode,
      'baseUrl': baseUrl,
      'isMockMode': isMockMode,
      'isDevelopmentMode': isDevelopmentMode,
      'isProductionMode': isProductionMode,
      'analyzeUrl': isMockMode ? 'mock service' : analyzeUrl,
      'fallbackUrls': fallbackUrls,
    };
  }
  
  /// Print configuration for debugging
  static void printConfig() {
    print('=== API Configuration ===');
    final config = getConfigSummary();
    config.forEach((key, value) {
      print('$key: $value');
    });
    print('========================');
  }
}

// API Configuration
const String API_BASE_URL = 'http://192.168.1.104:8000';  // Updated to use FastAPI port for local development

// Analysis Configuration
const int MAX_IMAGE_SIZE = 10 * 1024 * 1024; // 10MB
const int MAX_IMAGES_PER_REQUEST = 2;

// UI Constants
const double LOADING_OVERLAY_OPACITY = 0.7;
const Duration ANALYSIS_TIMEOUT = Duration(seconds: 30);
const Duration SUCCESS_OVERLAY_DURATION = Duration(seconds: 2);

class AppConstants {
  static const String apiBaseUrl = 'http://192.168.1.104:8000';  // Updated to use FastAPI port for local development
  
  // Add other constants as needed
  static const int maxImageSize = 10 * 1024 * 1024; // 10MB
  static const int maxImageDimension = 4096; // Maximum width/height
  static const Duration apiTimeout = Duration(seconds: 30);
  static const Duration connectionTimeout = Duration(seconds: 10);
  
  // UI Constants
  static const double loadingOverlayOpacity = 0.7;
  static const Duration analysisTimeout = Duration(seconds: 30);
  static const Duration successOverlayDuration = Duration(seconds: 2);
} 