import '../models/health_analysis.dart';

class NutritionCalculator {
  /// Calculates per-serving nutrition values from the given nutrition facts
  /// 
  /// This function handles different value bases (per 100g, per serving, etc.)
  /// and converts them to per-serving values for consistent display.
  static List<Nutrient> calculatePerServingValues(NutritionFacts nutritionFacts) {
    final servingSize = nutritionFacts.servingSize;
    final valueBasis = nutritionFacts.valueBasis;
    
    // Use the new structure if available, fallback to legacy
    List<Nutrient> nutrients;
    if (nutritionFacts.nutrientsPerServing.isNotEmpty) {
      // Already per serving, return as-is
      return nutritionFacts.nutrientsPerServing;
    } else if (nutritionFacts.nutrientsPer100g.isNotEmpty) {
      // Need to convert from per 100g to per serving
      nutrients = nutritionFacts.nutrientsPer100g;
    } else {
      // Fallback to legacy field
      nutrients = nutritionFacts.nutrients;
    }

    // If serving size is not available or is "N/A", return original values
    if (servingSize == 'N/A' || servingSize.isEmpty) {
      return nutrients;
    }

    // If values are already per serving, return original values
    if (valueBasis.toLowerCase().contains('serving')) {
      return nutrients;
    }

    // Parse serving size to get the numeric value
    final servingSizeValue = _parseWeight(servingSize);
    if (servingSizeValue == null) {
      return nutrients; // Can't parse serving size, return original
    }

    // Determine the basis weight (e.g., 100g from "per 100g")
    double basisWeight = 100.0; // Default to 100g
    if (valueBasis.toLowerCase().contains('100g') || valueBasis.toLowerCase().contains('100 g')) {
      basisWeight = 100.0;
    } else if (valueBasis.toLowerCase().contains('per container')) {
      // For per container, we can't calculate without knowing container size
      return nutrients;
    }

    // Calculate the conversion factor
    final conversionFactor = servingSizeValue / basisWeight;

    // Convert each nutrient value
    return nutrients.map((nutrient) {
      final convertedAmount = _convertNutrientAmount(nutrient.amount, conversionFactor);
      return Nutrient(
        nutrient: nutrient.nutrient,
        amount: convertedAmount,
        depth: nutrient.depth,
        confidence: nutrient.confidence, // Preserve the confidence score
      );
    }).toList();
  }

  /// Parses weight string (e.g., "40g", "1.5kg") and returns value in grams
  static double? _parseWeight(String weightStr) {
    final cleanStr = weightStr.trim().toLowerCase();
    
    // Regular expression to match number followed by optional unit
    final regex = RegExp(r'(\d+(?:\.\d+)?)\s*(g|kg|mg|oz|lb)?');
    final match = regex.firstMatch(cleanStr);
    
    if (match == null) return null;
    
    final numberStr = match.group(1);
    final unit = match.group(2) ?? 'g'; // Default to grams
    
    final number = double.tryParse(numberStr!);
    if (number == null) return null;
    
    // Convert to grams
    switch (unit) {
      case 'kg':
        return number * 1000;
      case 'mg':
        return number / 1000;
      case 'oz':
        return number * 28.3495; // 1 oz = 28.3495g
      case 'lb':
        return number * 453.592; // 1 lb = 453.592g
      case 'g':
      default:
        return number;
    }
  }

  /// Converts a nutrient amount string using the conversion factor
  static String _convertNutrientAmount(String amountStr, double conversionFactor) {
    final cleanStr = amountStr.trim();
    
    // Handle special cases
    if (cleanStr == '0' || cleanStr == '0g' || cleanStr == '0mg' || cleanStr == '0kcal') {
      return cleanStr;
    }
    
    // Regular expression to match number and unit
    final regex = RegExp(r'(\d+(?:\.\d+)?)\s*([a-zA-Z]+)');
    final match = regex.firstMatch(cleanStr);
    
    if (match == null) {
      // If we can't parse it, return original
      return amountStr;
    }
    
    final numberStr = match.group(1);
    final unit = match.group(2) ?? '';
    
    final number = double.tryParse(numberStr!);
    if (number == null) {
      return amountStr;
    }
    
    // Calculate new value
    final convertedValue = number * conversionFactor;
    
    // Format the result based on the unit and magnitude
    String formattedValue;
    if (unit.toLowerCase() == 'kcal' || unit.toLowerCase() == 'cal') {
      // For calories, show as integer if >= 1, otherwise 1 decimal
      formattedValue = convertedValue >= 1 
          ? convertedValue.round().toString()
          : convertedValue.toStringAsFixed(1);
    } else if (convertedValue >= 10) {
      // For values >= 10, show as integer
      formattedValue = convertedValue.round().toString();
    } else if (convertedValue >= 1) {
      // For values 1-10, show 1 decimal place
      formattedValue = convertedValue.toStringAsFixed(1);
    } else {
      // For values < 1, show 2 decimal places
      formattedValue = convertedValue.toStringAsFixed(2);
    }
    
    return '$formattedValue$unit';
  }
} 