import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';
import 'package:mobileapp/models/health_analysis.dart';
import 'package:mobileapp/models/subscription.dart';
import 'package:mobileapp/services/api_service.dart';
import 'package:mobileapp/services/database_service.dart';
import 'package:mobileapp/widgets/shareable_analysis_card.dart';
import 'package:mobileapp/utils/nutrition_calculator.dart';

enum NutritionViewMode {
  perServing,
  per100g,
}

class AnalysisProvider with ChangeNotifier {
  final ApiService _apiService;
  final DatabaseService _databaseService;
  
  HealthAnalysis? _lastAnalysis;
  int? _currentAnalysisId; // Track the current analysis database ID
  File? _ingredientsImage;
  File? _nutritionImage;
  String? _error;
  bool _isLoading = false;
  List<Map<String, dynamic>> _historyWithIds = [];
  Subscription? _currentSubscription;
  NutritionViewMode _nutritionViewMode = NutritionViewMode.perServing;

  AnalysisProvider(this._apiService) : _databaseService = DatabaseService.instance;

  HealthAnalysis? get lastAnalysis => _lastAnalysis;
  int? get currentAnalysisId => _currentAnalysisId;
  File? get ingredientsImage => _ingredientsImage;
  File? get nutritionImage => _nutritionImage;
  String? get error => _error;
  bool get isLoading => _isLoading;
  bool get hasImages => _ingredientsImage != null || _nutritionImage != null;
  bool get canAnalyze => _ingredientsImage != null; // At least ingredients image is required
  List<Map<String, dynamic>> get historyWithIds => _historyWithIds;
  Subscription? get currentSubscription => _currentSubscription;
  NutritionViewMode get nutritionViewMode => _nutritionViewMode;

  /// Get history as HealthAnalysis objects
  List<HealthAnalysis> get historyList {
    return _historyWithIds.map((item) {
      try {
        final analysisData = item['analysis_data'] as Map<String, dynamic>;
        return HealthAnalysis.fromJson(analysisData);
      } catch (e) {
        print('Error parsing analysis data: $e');
        return null;
      }
    }).where((analysis) => analysis != null).cast<HealthAnalysis>().toList();
  }

  /// Get the current nutrients list based on the selected view mode
  List<Nutrient> getCurrentNutrients() {
    if (_lastAnalysis?.nutritionFacts == null) return [];
    
    final nutritionFacts = _lastAnalysis!.nutritionFacts;
    
    switch (_nutritionViewMode) {
      case NutritionViewMode.perServing:
        print('DEBUG: Getting per serving nutrients');
        print('DEBUG: nutrientsPerServing length: ${nutritionFacts.nutrientsPerServing.length}');
        if (nutritionFacts.nutrientsPerServing.isNotEmpty) {
          print('DEBUG: Using nutrientsPerServing directly');
          return List<Nutrient>.from(nutritionFacts.nutrientsPerServing);
        }
        // Fallback to calculated per serving values
        print('DEBUG: Calculating per serving values from 100g');
        return List<Nutrient>.from(NutritionCalculator.calculatePerServingValues(nutritionFacts));
      
      case NutritionViewMode.per100g:
        print('DEBUG: Getting per 100g nutrients');
        print('DEBUG: nutrientsPer100g length: ${nutritionFacts.nutrientsPer100g.length}');
        if (nutritionFacts.nutrientsPer100g.isNotEmpty) {
          print('DEBUG: Using nutrientsPer100g directly');
          return List<Nutrient>.from(nutritionFacts.nutrientsPer100g);
        }
        // Fallback to legacy field or original nutrients
        print('DEBUG: Using legacy nutrients field');
        return List<Nutrient>.from(nutritionFacts.nutrients);
    }
  }

  /// Get the display text for the current nutrition view mode
  String get currentNutritionBasis {
    switch (_nutritionViewMode) {
      case NutritionViewMode.perServing:
        final servingSize = _lastAnalysis?.nutritionFacts.servingSize;
        if (servingSize != null && servingSize != 'N/A' && servingSize.isNotEmpty) {
          return 'Per $servingSize';
        }
        return 'Per Serving';
      case NutritionViewMode.per100g:
        return 'Per 100g';
    }
  }

  /// Toggle the nutrition view mode
  void toggleNutritionViewMode(NutritionViewMode mode) {
    if (_nutritionViewMode != mode) {
      _nutritionViewMode = mode;
      notifyListeners();
    }
  }

  void setIngredientsImage(File image) {
    _ingredientsImage = image;
    notifyListeners();
  }

  void setNutritionImage(File image) {
    _nutritionImage = image;
    notifyListeners();
  }

  void clearIngredientsImage() {
    _ingredientsImage = null;
    notifyListeners();
  }

  void clearNutritionImage() {
    _nutritionImage = null;
    notifyListeners();
  }

  void clearAllImages() {
    _ingredientsImage = null;
    _nutritionImage = null;
    notifyListeners();
  }

  Future<void> analyzeProduct(BuildContext context) async {
    if (!canAnalyze) {
      _error = 'At least an ingredients image is required for analysis';
      notifyListeners();
      return;
    }

    try {
      _isLoading = true;
      _error = null;
      // Clear previous analysis for optimistic UI
      _lastAnalysis = null;
      notifyListeners();

      // Check scan entitlement before proceeding
      final entitlementResult = await _databaseService.checkScanEntitlement();
      final canScan = entitlementResult['canScan'] as bool;

      if (!canScan) {
        // User has reached their scan limit
        _isLoading = false;
        notifyListeners();
        
        // Show SnackBar with limit message
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You have reached your scan limit for this month.'),
              backgroundColor: Colors.orange,
            ),
          );
          
          // Navigate to subscription screen
          Navigator.pushNamed(context, '/subscription');
        }
        return;
      }

      final images = <File>[];
      if (_ingredientsImage != null) images.add(_ingredientsImage!);
      if (_nutritionImage != null) images.add(_nutritionImage!);

      final result = await _apiService.analyzeImages(images);
      _lastAnalysis = result;
      _error = null;

      // Only increment scan usage if analysis was successful
      await _databaseService.incrementScanUsage();
      
      // Auto-save the analysis to history
      try {
        print('Auto-saving analysis: ${result.productIdentity.name}');
        final analysisId = await _databaseService.saveAnalysis(result);
        _currentAnalysisId = analysisId;
        print('Analysis saved with ID: $analysisId');
        // Refresh the history list to reflect the new entry
        await loadHistory();
        print('History refreshed, count: ${_historyWithIds.length}');
      } catch (e) {
        print('Error auto-saving analysis: $e');
        // Don't fail the analysis if save fails
      }
      
      // Reload subscription data to update the UI with new scan count
      await loadCurrentUserSubscription();
      
    } catch (e) {
      _error = e.toString();
      _lastAnalysis = null; // Clear analysis on error
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> retryLastAnalysis(BuildContext context) async {
    await analyzeProduct(context);
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  void reset() {
    _lastAnalysis = null;
    _currentAnalysisId = null;
    _ingredientsImage = null;
    _nutritionImage = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  /// Save the current analysis to the database
  Future<bool> saveCurrentAnalysis() async {
    if (_lastAnalysis == null) {
      return false;
    }

    try {
      final analysisId = await _databaseService.saveAnalysis(_lastAnalysis!);
      _currentAnalysisId = analysisId;
      // Refresh the history list to reflect the new entry
      await loadHistory();
      return true;
    } catch (e) {
      print('Error saving analysis: $e');
      return false;
    }
  }

  /// Load history from DatabaseService
  Future<void> loadHistory() async {
    try {
      _historyWithIds = await _databaseService.getAnalysesWithIds();
      notifyListeners();
    } catch (e) {
      print('Error loading history: $e');
      _historyWithIds = [];
      notifyListeners();
    }
  }

  /// Delete an analysis by its database ID
  Future<void> deleteAnalysis(int analysisId) async {
    try {
      // Delete from database
      await _databaseService.deleteAnalysis(analysisId);
      
      // Remove from local state
      _historyWithIds.removeWhere((item) => item['id'] == analysisId);
      notifyListeners();
      
    } catch (e) {
      print('Error deleting analysis: $e');
    }
  }

  /// Toggle favorite status of an analysis
  Future<void> toggleFavorite(int analysisId, bool currentStatus) async {
    try {
      await _databaseService.toggleFavorite(analysisId, currentStatus);
      // Update the is_favorite property of the corresponding item in the local state list
      final itemIndex = _historyWithIds.indexWhere((item) => item['id'] == analysisId);
      if (itemIndex != -1) {
        _historyWithIds[itemIndex]['is_favorite'] = !currentStatus;
        notifyListeners();
      }
    } catch (e) {
      print('Error toggling favorite: $e');
    }
  }

  /// Get favorites as a filtered list from the loaded history
  List<HealthAnalysis> get favoritesList {
    return historyList.where((analysis) => analysis.isFavorite).toList();
  }

  /// Get favorites with IDs for operations
  List<Map<String, dynamic>> get favoritesWithIds {
    return _historyWithIds.where((item) => item['is_favorite'] == true).toList();
  }

  /// Check if the current analysis is already saved
  bool get isCurrentAnalysisSaved => _currentAnalysisId != null;

  /// Check if a specific analysis is already saved in the database
  void checkSaveStatus(HealthAnalysis analysis) {
    // This method updates the internal state to reflect whether the given analysis is saved
    // For now, we'll update the _lastAnalysis if it matches the provided analysis
    if (_lastAnalysis != null && 
        _lastAnalysis!.productIdentity.name == analysis.productIdentity.name) {
      // The analysis is the same as our current one, so we can use our existing logic
      // The isCurrentAnalysisSaved getter will handle the check
      // Removed notifyListeners() to prevent setState during build error
    }
  }

  // Legacy method for backward compatibility
  Future<void> analyzeImages(List<String> imagePaths, BuildContext context) async {
    if (imagePaths.isNotEmpty) {
      _ingredientsImage = File(imagePaths.first);
      if (imagePaths.length > 1) {
        _nutritionImage = File(imagePaths[1]);
      }
    }
    await analyzeProduct(context);
  }

  /// Capture and share analysis as an image
  Future<void> captureAndShareAnalysis(HealthAnalysis analysis) async {
    try {
      // Create screenshot controller
      final screenshotController = ScreenshotController();
      
      // Capture the ShareableAnalysisCard widget as image
      final Uint8List imageBytes = await screenshotController.captureFromWidget(
        Material(
          child: ShareableAnalysisCard(analysis: analysis),
        ),
        pixelRatio: 3.0, // High quality image
      );
      
      // Get temporary directory
      final directory = await getTemporaryDirectory();
      final imagePath = '${directory.path}/analysis_${DateTime.now().millisecondsSinceEpoch}.png';
      
      // Save image to file
      final file = File(imagePath);
      await file.writeAsBytes(imageBytes);
      
      // Share the image
      await Share.shareXFiles(
        [XFile(imagePath)],
        text: 'Check out this ingredients analysis for ${analysis.productIdentity.name}!',
      );
      
      // Clean up the temporary file after sharing
      // Note: We'll let the system handle cleanup of temp files
      
    } catch (e) {
      print('Error sharing analysis: $e');
      // Could set an error state here if needed
    }
  }

  /// Load current user's subscription data
  Future<void> loadCurrentUserSubscription() async {
    try {
      _currentSubscription = await _databaseService.getCurrentUserSubscription();
      notifyListeners();
    } catch (e) {
      print('Error loading subscription: $e');
      // Set default free subscription on error
      _currentSubscription = const Subscription(
        plan: 'free',
        scanUsage: 0,
        scanLimit: 10,
        isActive: true,
      );
      notifyListeners();
    }
  }

  /// Check if user can perform a scan based on their subscription
  bool get canPerformScan {
    if (_currentSubscription == null) return false;
    return _currentSubscription!.canScan;
  }

  /// Get subscription display text for the chip
  String get subscriptionDisplayText {
    if (_currentSubscription == null) return 'Loading...';
    
    if (_currentSubscription!.isPremium) {
      return _currentSubscription!.displayName;
    } else {
      return '${_currentSubscription!.scanUsage} / ${_currentSubscription!.scanLimit} Scans';
    }
  }

  /// Get current scan usage for the circular badge
  int get currentScanUsage {
    if (_currentSubscription == null) return 0;
    return _currentSubscription!.scanUsage;
  }



  /// Load an analysis from history/favorites by its database ID
  void loadAnalysisFromHistory(int analysisId, HealthAnalysis analysis) {
    _lastAnalysis = analysis;
    _currentAnalysisId = analysisId;
    _error = null;
    notifyListeners();
  }

}