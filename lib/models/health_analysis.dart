import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:json_annotation/json_annotation.dart';

part 'health_analysis.g.dart';

// =======================================================================
// == Recursive Sanitizer: This function fixes AI inconsistencies.      ==
// =======================================================================
dynamic _recursiveJsonDecode(dynamic value) {
  // Announce the type of value we are currently processing.
  debugPrint('>>> Sanitizer working on value of type: ${value.runtimeType}');

  if (value is String) {
    // If the value is a string, check if it looks like a JSON object or array.
    if (value.trim().startsWith('{') && value.trim().endsWith('}')) {
      try {
        // It looks like a JSON object, so we decode it.
        final decoded = jsonDecode(value);
        debugPrint('>>> Sanitizer DECODED a string to a Map.');
        // After decoding, we run the result back through the sanitizer in case of nested issues.
        return _recursiveJsonDecode(decoded);
      } catch (e) {
        // It looked like JSON but wasn't valid. Return the original string.
        return value;
      }
    }
    // It's just a regular string, return it.
    return value;
  } else if (value is Map<String, dynamic>) {
    // If it's a map, recursively sanitize each of its values.
    return value.map((key, val) => MapEntry(key, _recursiveJsonDecode(val)));
  } else if (value is List) {
    // If it's a list, recursively sanitize each of its elements.
    return value.map((item) => _recursiveJsonDecode(item)).toList();
  }

  // It's a num, bool, or null, so we return it as is.
  return value;
}


// =======================================================================
// == Main HealthAnalysis Class                                       ==
// =======================================================================
@JsonSerializable(explicitToJson: true)
class HealthAnalysis {
  final DetectionStatus? detectionStatus;
  final ProductIdentity productIdentity;
  final OverallAssessment overallAssessment;
  final ComparativeAnalysis? comparativeAnalysis;
  final HealthContext? healthContext;
  final DetailedAnalysis detailedAnalysis;
  @JsonKey(defaultValue: [])
  final List<IngredientAnalysisItem> ingredientsAnalysis;
  final NutritionFacts nutritionFacts;
  final ConsumptionGuide consumptionGuide;
  @JsonKey(defaultValue: [])
  final List<String> healthierAlternatives;
  final AllergenAlert? allergenAlert;
  final DateTime savedAt;
  @JsonKey(defaultValue: false)
  final bool isFavorite;

  HealthAnalysis({
    this.detectionStatus,
    required this.productIdentity,
    required this.overallAssessment,
    this.comparativeAnalysis,
    this.healthContext,
    required this.detailedAnalysis,
    required this.ingredientsAnalysis,
    required this.nutritionFacts,
    required this.consumptionGuide,
    required this.healthierAlternatives,
    this.allergenAlert,
    DateTime? savedAt,
    this.isFavorite = false,
  }) : savedAt = savedAt ?? DateTime.now();

  // The new, fully instrumented fromJson factory
  factory HealthAnalysis.fromJson(Map<String, dynamic> json) {
    // This helper function tries to parse a nested object.
    // If it fails, it will print the EXACT key that caused the crash.
    T _parseNested<T>(
      String key,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      final value = json[key];
      if (value == null) {
        // If the key doesn't exist, we can't proceed.
        throw Exception('CRITICAL: Required key "$key" is null.');
      }
      try {
        if (value is String) {
          // If the value is a string, we try to decode it first.
          return fromJson(jsonDecode(value) as Map<String, dynamic>);
        }
        // Otherwise, we assume it's already a Map.
        return fromJson(value as Map<String, dynamic>);
      } catch (e) {
        // This is the part that will give us the answer.
        debugPrint('!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!');
        debugPrint('!!! FAILED TO PARSE KEY: "$key"');
        debugPrint('!!! THE VALUE WAS: $value');
        debugPrint('!!! ITS TYPE WAS: ${value.runtimeType}');
        debugPrint('!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!');
        rethrow;
      }
    }

    // Helper for lists of objects
    List<T> _parseNestedList<T>(
      String key,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      final value = json[key] as List? ?? [];
      return value.map((item) {
        try {
          if (item is String) {
            return fromJson(jsonDecode(item) as Map<String, dynamic>);
          }
          return fromJson(item as Map<String, dynamic>);
        } catch (e) {
          debugPrint('!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!');
          debugPrint('!!! FAILED TO PARSE AN ITEM IN LIST: "$key"');
          debugPrint('!!! THE ITEM WAS: $item');
          debugPrint('!!! ITS TYPE WAS: ${item.runtimeType}');
          debugPrint('!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!!');
          rethrow;
        }
      }).toList();
    }

    // We now manually build the HealthAnalysis object.
    return HealthAnalysis(
      detectionStatus: json['detectionStatus'] != null ? _parseNested('detectionStatus', DetectionStatus.fromJson) : null,
      productIdentity: _parseNested('productIdentity', ProductIdentity.fromJson),
      overallAssessment: _parseNested('overallAssessment', OverallAssessment.fromJson),
      comparativeAnalysis: json['comparativeAnalysis'] != null ? _parseNested('comparativeAnalysis', ComparativeAnalysis.fromJson) : null,
      healthContext: json['healthContext'] != null ? _parseNested('healthContext', HealthContext.fromJson) : null,
      detailedAnalysis: _parseNested('detailedAnalysis', DetailedAnalysis.fromJson),
      ingredientsAnalysis: _parseNestedList('ingredientsAnalysis', IngredientAnalysisItem.fromJson),
      nutritionFacts: _parseNested('nutritionFacts', NutritionFacts.fromJson),
      consumptionGuide: _parseNested('consumptionGuide', ConsumptionGuide.fromJson),
      healthierAlternatives: (json['healthierAlternatives'] as List? ?? []).map((e) => e.toString()).toList(),
      allergenAlert: json['allergenAlert'] != null ? _parseNested('allergenAlert', AllergenAlert.fromJson) : null,
      savedAt: json['savedAt'] != null ? DateTime.parse(json['savedAt']) : DateTime.now(),
      isFavorite: json['isFavorite'] ?? false,
    );
  }

  Map<String, dynamic> toJson() => _$HealthAnalysisToJson(this);

  HealthAnalysis copyWith({
    DetectionStatus? detectionStatus,
    ProductIdentity? productIdentity,
    OverallAssessment? overallAssessment,
    ComparativeAnalysis? comparativeAnalysis,
    HealthContext? healthContext,
    DetailedAnalysis? detailedAnalysis,
    List<IngredientAnalysisItem>? ingredientsAnalysis,
    NutritionFacts? nutritionFacts,
    ConsumptionGuide? consumptionGuide,
    List<String>? healthierAlternatives,
    AllergenAlert? allergenAlert,
    DateTime? savedAt,
    bool? isFavorite,
  }) {
    return HealthAnalysis(
      detectionStatus: detectionStatus ?? this.detectionStatus,
      productIdentity: productIdentity ?? this.productIdentity,
      overallAssessment: overallAssessment ?? this.overallAssessment,
      comparativeAnalysis: comparativeAnalysis ?? this.comparativeAnalysis,
      healthContext: healthContext ?? this.healthContext,
      detailedAnalysis: detailedAnalysis ?? this.detailedAnalysis,
      ingredientsAnalysis: ingredientsAnalysis ?? this.ingredientsAnalysis,
      nutritionFacts: nutritionFacts ?? this.nutritionFacts,
      consumptionGuide: consumptionGuide ?? this.consumptionGuide,
      healthierAlternatives: healthierAlternatives ?? this.healthierAlternatives,
      allergenAlert: allergenAlert ?? this.allergenAlert,
      savedAt: savedAt ?? this.savedAt,
      isFavorite: isFavorite ?? this.isFavorite,
    );
  }
}

// =======================================================================
// == All Sub-models                                                  ==
// == Add explicitToJson: true to all @JsonSerializable annotations   ==
// =======================================================================

@JsonSerializable(explicitToJson: true)
class ProductIdentity {
  @JsonKey(defaultValue: 'Unknown Product')
  final String name;
  @JsonKey(defaultValue: 'Unknown Brand')
  final String brand;
  @JsonKey(defaultValue: 'Unknown Category')
  final String inferredCategory;

  ProductIdentity({
    required this.name,
    required this.brand,
    required this.inferredCategory,
  });

  factory ProductIdentity.fromJson(Map<String, dynamic> json) =>
      _$ProductIdentityFromJson(json);
  Map<String, dynamic> toJson() => _$ProductIdentityToJson(this);
}

@JsonSerializable(explicitToJson: true)
class OverallAssessment {
  @JsonKey(defaultValue: 0)
  final int overallScore;
  @JsonKey(defaultValue: 'N/A')
  final String letterGrade;
  @JsonKey(defaultValue: 'Unknown')
  final String category;
  @JsonKey(defaultValue: 'No summary available')
  final String oneLineSummary;
  @JsonKey(defaultValue: 'Unknown')
  final String processingScore;

  OverallAssessment({
    required this.overallScore,
    required this.letterGrade,
    required this.category,
    required this.oneLineSummary,
    required this.processingScore,
  });

  factory OverallAssessment.fromJson(Map<String, dynamic> json) =>
      _$OverallAssessmentFromJson(json);
  Map<String, dynamic> toJson() => _$OverallAssessmentToJson(this);
}

@JsonSerializable(explicitToJson: true)
class ComparativeAnalysis {
  @JsonKey(defaultValue: 0)
  final int purityScore;
  @JsonKey(defaultValue: 'N/A')
  final String purityGrade;
  @JsonKey(defaultValue: 'No purity analysis available')
  final String puritySummary;

  ComparativeAnalysis({
    required this.purityScore,
    required this.purityGrade,
    required this.puritySummary,
  });

  factory ComparativeAnalysis.fromJson(Map<String, dynamic> json) =>
      _$ComparativeAnalysisFromJson(json);
  Map<String, dynamic> toJson() => _$ComparativeAnalysisToJson(this);
}

@JsonSerializable(explicitToJson: true)
class HealthContext {
  @JsonKey(defaultValue: [])
  final List<String> potentialHealthBenefits;
  @JsonKey(defaultValue: [])
  final List<String> potentialHealthRisks;

  HealthContext({
    required this.potentialHealthBenefits,
    required this.potentialHealthRisks,
  });

  factory HealthContext.fromJson(Map<String, dynamic> json) =>
      _$HealthContextFromJson(json);
  Map<String, dynamic> toJson() => _$HealthContextToJson(this);
}

@JsonSerializable(explicitToJson: true)
class DetailedAnalysis {
  @JsonKey(defaultValue: [])
  final List<String> pros;
  
  @JsonKey(defaultValue: [])
  final List<String> cons;
  
  @JsonKey(defaultValue: [])
  final List<String> redFlags;

  DetailedAnalysis({
    required this.pros,
    required this.cons,
    required this.redFlags,
  });

  factory DetailedAnalysis.fromJson(Map<String, dynamic> json) {
    return DetailedAnalysis(
      pros: (json['pros'] as List? ?? []).map((e) => e.toString()).toList(),
      cons: (json['cons'] as List? ?? []).map((e) => e.toString()).toList(),
      redFlags: (json['redFlags'] as List? ?? []).map((e) => e.toString()).toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'pros': pros,
    'cons': cons,
    'redFlags': redFlags,
  };
}

@JsonSerializable(explicitToJson: true)
class IngredientAnalysisItem {
  @JsonKey(defaultValue: 'Unknown Ingredient')
  final String name;
  @JsonKey(defaultValue: 0)
  final int score;
  @JsonKey(defaultValue: 'neutral')
  final String impact;
  @JsonKey(defaultValue: 'Unknown')
  final String category;
  @JsonKey(defaultValue: 'No analysis available')
  final String reason;
  @JsonKey(defaultValue: 'No description available')
  final String oneLineDescription;

  IngredientAnalysisItem({
    required this.name,
    required this.score,
    required this.impact,
    required this.category,
    required this.reason,
    required this.oneLineDescription,
  });

  factory IngredientAnalysisItem.fromJson(Map<String, dynamic> json) =>
      _$IngredientAnalysisItemFromJson(json);
  Map<String, dynamic> toJson() => _$IngredientAnalysisItemToJson(this);
}

@JsonSerializable(explicitToJson: true)
class DetectionStatus {
  @JsonKey(defaultValue: false)
  final bool ingredientsFound;
  @JsonKey(defaultValue: false)
  final bool nutritionFactsFound;

  DetectionStatus({
    required this.ingredientsFound,
    required this.nutritionFactsFound,
  });

  factory DetectionStatus.fromJson(Map<String, dynamic> json) =>
      _$DetectionStatusFromJson(json);
  Map<String, dynamic> toJson() => _$DetectionStatusToJson(this);
}

@JsonSerializable()
class Nutrient {
  @JsonKey(defaultValue: 'Unknown Nutrient')
  final String nutrient;

  @JsonKey(defaultValue: 'N/A')
  final String amount;

  @JsonKey(defaultValue: 0)
  final int depth;

  @JsonKey(defaultValue: 1.0)
  final double confidence;

  Nutrient({
    required this.nutrient,
    required this.amount,
    required this.depth,
    this.confidence = 1.0,
  });

  factory Nutrient.fromJson(Map<String, dynamic> json) =>
      _$NutrientFromJson(json);
  Map<String, dynamic> toJson() => _$NutrientToJson(this);
}

@JsonSerializable(explicitToJson: true)
class NutritionReasoning {
  @JsonKey(defaultValue: [])
  final List<String> identifiedColumns;
  
  @JsonKey(defaultValue: '')
  final String chosenPrimaryColumn;
  
  @JsonKey(defaultValue: [])
  final List<String> identifiedRows;
  
  @JsonKey(defaultValue: [])
  final List<String> extractionWarnings;
  
  @JsonKey(defaultValue: [])
  final List<String> validationWarnings;
  
  @JsonKey(defaultValue: 1.0)
  final double overallConfidence;

  NutritionReasoning({
    required this.identifiedColumns,
    required this.chosenPrimaryColumn,
    required this.identifiedRows,
    required this.extractionWarnings,
    required this.validationWarnings,
    required this.overallConfidence,
  });

  factory NutritionReasoning.fromJson(Map<String, dynamic> json) =>
      _$NutritionReasoningFromJson(json);
  Map<String, dynamic> toJson() => _$NutritionReasoningToJson(this);
}

@JsonSerializable(explicitToJson: true)
class NutritionFacts {
  @JsonKey(defaultValue: 'N/A')
  final String servingSize;
  @JsonKey(defaultValue: 'per serving')
  final String valueBasis;
  
  final NutritionReasoning? reasoning;
  
  @JsonKey(defaultValue: [])
  final List<Nutrient> nutrientsPer100g;
  
  @JsonKey(defaultValue: [])
  final List<Nutrient> nutrientsPerServing;
  
  // Legacy field for backward compatibility
  @JsonKey(defaultValue: [])
  final List<Nutrient> nutrients;

  NutritionFacts({
    required this.servingSize,
    required this.valueBasis,
    this.reasoning,
    required this.nutrientsPer100g,
    required this.nutrientsPerServing,
    required this.nutrients,
  });

  factory NutritionFacts.fromJson(Map<String, dynamic> json) =>
      _$NutritionFactsFromJson(json);
  Map<String, dynamic> toJson() => _$NutritionFactsToJson(this);
  
  /// Get the primary nutrients list based on what's available
  List<Nutrient> get primaryNutrients {
    if (nutrientsPerServing.isNotEmpty) return nutrientsPerServing;
    if (nutrientsPer100g.isNotEmpty) return nutrientsPer100g;
    return nutrients; // Fallback to legacy field
  }
  
  /// Get the display basis for the primary nutrients
  String get primaryBasis {
    if (nutrientsPerServing.isNotEmpty) return 'per serving';
    if (nutrientsPer100g.isNotEmpty) return 'per 100g';
    return valueBasis; // Fallback to legacy field
  }
}

@JsonSerializable(explicitToJson: true)
class ConsumptionGuide {
  @JsonKey(defaultValue: 'No recommendation available')
  final String recommendedFrequency;
  @JsonKey(defaultValue: 'No guidance available')
  final String portionGuidance;
  @JsonKey(defaultValue: 'General audience')
  final String targetAudience;

  ConsumptionGuide({
    required this.recommendedFrequency,
    required this.portionGuidance,
    required this.targetAudience,
  });

  factory ConsumptionGuide.fromJson(Map<String, dynamic> json) =>
      _$ConsumptionGuideFromJson(json);
  Map<String, dynamic> toJson() => _$ConsumptionGuideToJson(this);
}

@JsonSerializable(explicitToJson: true)
class AllergenAlert {
  @JsonKey(defaultValue: [])
  final List<String> containsAllergens;
  @JsonKey(defaultValue: 'No allergen information available')
  final String allergenStatement;

  AllergenAlert({
    required this.containsAllergens,
    required this.allergenStatement,
  });

  factory AllergenAlert.fromJson(Map<String, dynamic> json) =>
      _$AllergenAlertFromJson(json);
  Map<String, dynamic> toJson() => _$AllergenAlertToJson(this);
}

