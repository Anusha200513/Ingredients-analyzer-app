// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'health_analysis.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

HealthAnalysis _$HealthAnalysisFromJson(Map<String, dynamic> json) =>
    HealthAnalysis(
      detectionStatus: json['detectionStatus'] == null
          ? null
          : DetectionStatus.fromJson(
              json['detectionStatus'] as Map<String, dynamic>),
      productIdentity: ProductIdentity.fromJson(
          json['productIdentity'] as Map<String, dynamic>),
      overallAssessment: OverallAssessment.fromJson(
          json['overallAssessment'] as Map<String, dynamic>),
      comparativeAnalysis: json['comparativeAnalysis'] == null
          ? null
          : ComparativeAnalysis.fromJson(
              json['comparativeAnalysis'] as Map<String, dynamic>),
      healthContext: json['healthContext'] == null
          ? null
          : HealthContext.fromJson(
              json['healthContext'] as Map<String, dynamic>),
      detailedAnalysis: DetailedAnalysis.fromJson(
          json['detailedAnalysis'] as Map<String, dynamic>),
      ingredientsAnalysis: (json['ingredientsAnalysis'] as List<dynamic>?)
              ?.map((e) =>
                  IngredientAnalysisItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      nutritionFacts: NutritionFacts.fromJson(
          json['nutritionFacts'] as Map<String, dynamic>),
      consumptionGuide: ConsumptionGuide.fromJson(
          json['consumptionGuide'] as Map<String, dynamic>),
      healthierAlternatives: (json['healthierAlternatives'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      allergenAlert: json['allergenAlert'] == null
          ? null
          : AllergenAlert.fromJson(
              json['allergenAlert'] as Map<String, dynamic>),
      savedAt: json['savedAt'] == null
          ? null
          : DateTime.parse(json['savedAt'] as String),
      isFavorite: json['isFavorite'] as bool? ?? false,
    );

Map<String, dynamic> _$HealthAnalysisToJson(HealthAnalysis instance) =>
    <String, dynamic>{
      'detectionStatus': instance.detectionStatus?.toJson(),
      'productIdentity': instance.productIdentity.toJson(),
      'overallAssessment': instance.overallAssessment.toJson(),
      'comparativeAnalysis': instance.comparativeAnalysis?.toJson(),
      'healthContext': instance.healthContext?.toJson(),
      'detailedAnalysis': instance.detailedAnalysis.toJson(),
      'ingredientsAnalysis':
          instance.ingredientsAnalysis.map((e) => e.toJson()).toList(),
      'nutritionFacts': instance.nutritionFacts.toJson(),
      'consumptionGuide': instance.consumptionGuide.toJson(),
      'healthierAlternatives': instance.healthierAlternatives,
      'allergenAlert': instance.allergenAlert?.toJson(),
      'savedAt': instance.savedAt.toIso8601String(),
      'isFavorite': instance.isFavorite,
    };

ProductIdentity _$ProductIdentityFromJson(Map<String, dynamic> json) =>
    ProductIdentity(
      name: json['name'] as String? ?? 'Unknown Product',
      brand: json['brand'] as String? ?? 'Unknown Brand',
      inferredCategory:
          json['inferredCategory'] as String? ?? 'Unknown Category',
    );

Map<String, dynamic> _$ProductIdentityToJson(ProductIdentity instance) =>
    <String, dynamic>{
      'name': instance.name,
      'brand': instance.brand,
      'inferredCategory': instance.inferredCategory,
    };

OverallAssessment _$OverallAssessmentFromJson(Map<String, dynamic> json) =>
    OverallAssessment(
      overallScore: (json['overallScore'] as num?)?.toInt() ?? 0,
      letterGrade: json['letterGrade'] as String? ?? 'N/A',
      category: json['category'] as String? ?? 'Unknown',
      oneLineSummary:
          json['oneLineSummary'] as String? ?? 'No summary available',
      processingScore: json['processingScore'] as String? ?? 'Unknown',
    );

Map<String, dynamic> _$OverallAssessmentToJson(OverallAssessment instance) =>
    <String, dynamic>{
      'overallScore': instance.overallScore,
      'letterGrade': instance.letterGrade,
      'category': instance.category,
      'oneLineSummary': instance.oneLineSummary,
      'processingScore': instance.processingScore,
    };

ComparativeAnalysis _$ComparativeAnalysisFromJson(Map<String, dynamic> json) =>
    ComparativeAnalysis(
      purityScore: (json['purityScore'] as num?)?.toInt() ?? 0,
      purityGrade: json['purityGrade'] as String? ?? 'N/A',
      puritySummary:
          json['puritySummary'] as String? ?? 'No purity analysis available',
    );

Map<String, dynamic> _$ComparativeAnalysisToJson(
        ComparativeAnalysis instance) =>
    <String, dynamic>{
      'purityScore': instance.purityScore,
      'purityGrade': instance.purityGrade,
      'puritySummary': instance.puritySummary,
    };

HealthContext _$HealthContextFromJson(Map<String, dynamic> json) =>
    HealthContext(
      potentialHealthBenefits:
          (json['potentialHealthBenefits'] as List<dynamic>?)
                  ?.map((e) => e as String)
                  .toList() ??
              [],
      potentialHealthRisks: (json['potentialHealthRisks'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
    );

Map<String, dynamic> _$HealthContextToJson(HealthContext instance) =>
    <String, dynamic>{
      'potentialHealthBenefits': instance.potentialHealthBenefits,
      'potentialHealthRisks': instance.potentialHealthRisks,
    };

DetailedAnalysis _$DetailedAnalysisFromJson(Map<String, dynamic> json) =>
    DetailedAnalysis(
      pros:
          (json['pros'] as List<dynamic>?)?.map((e) => e as String).toList() ??
              [],
      cons:
          (json['cons'] as List<dynamic>?)?.map((e) => e as String).toList() ??
              [],
      redFlags: (json['redFlags'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
    );

Map<String, dynamic> _$DetailedAnalysisToJson(DetailedAnalysis instance) =>
    <String, dynamic>{
      'pros': instance.pros,
      'cons': instance.cons,
      'redFlags': instance.redFlags,
    };

IngredientAnalysisItem _$IngredientAnalysisItemFromJson(
        Map<String, dynamic> json) =>
    IngredientAnalysisItem(
      name: json['name'] as String? ?? 'Unknown Ingredient',
      score: (json['score'] as num?)?.toInt() ?? 0,
      impact: json['impact'] as String? ?? 'neutral',
      category: json['category'] as String? ?? 'Unknown',
      reason: json['reason'] as String? ?? 'No analysis available',
      oneLineDescription:
          json['oneLineDescription'] as String? ?? 'No description available',
    );

Map<String, dynamic> _$IngredientAnalysisItemToJson(
        IngredientAnalysisItem instance) =>
    <String, dynamic>{
      'name': instance.name,
      'score': instance.score,
      'impact': instance.impact,
      'category': instance.category,
      'reason': instance.reason,
      'oneLineDescription': instance.oneLineDescription,
    };

DetectionStatus _$DetectionStatusFromJson(Map<String, dynamic> json) =>
    DetectionStatus(
      ingredientsFound: json['ingredientsFound'] as bool? ?? false,
      nutritionFactsFound: json['nutritionFactsFound'] as bool? ?? false,
    );

Map<String, dynamic> _$DetectionStatusToJson(DetectionStatus instance) =>
    <String, dynamic>{
      'ingredientsFound': instance.ingredientsFound,
      'nutritionFactsFound': instance.nutritionFactsFound,
    };

Nutrient _$NutrientFromJson(Map<String, dynamic> json) => Nutrient(
      nutrient: json['nutrient'] as String? ?? 'Unknown Nutrient',
      amount: json['amount'] as String? ?? 'N/A',
      depth: (json['depth'] as num?)?.toInt() ?? 0,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 1.0,
    );

Map<String, dynamic> _$NutrientToJson(Nutrient instance) => <String, dynamic>{
      'nutrient': instance.nutrient,
      'amount': instance.amount,
      'depth': instance.depth,
      'confidence': instance.confidence,
    };

NutritionReasoning _$NutritionReasoningFromJson(Map<String, dynamic> json) =>
    NutritionReasoning(
      identifiedColumns: (json['identifiedColumns'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      chosenPrimaryColumn: json['chosenPrimaryColumn'] as String? ?? '',
      identifiedRows: (json['identifiedRows'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      extractionWarnings: (json['extractionWarnings'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      validationWarnings: (json['validationWarnings'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      overallConfidence: (json['overallConfidence'] as num?)?.toDouble() ?? 1.0,
    );

Map<String, dynamic> _$NutritionReasoningToJson(NutritionReasoning instance) =>
    <String, dynamic>{
      'identifiedColumns': instance.identifiedColumns,
      'chosenPrimaryColumn': instance.chosenPrimaryColumn,
      'identifiedRows': instance.identifiedRows,
      'extractionWarnings': instance.extractionWarnings,
      'validationWarnings': instance.validationWarnings,
      'overallConfidence': instance.overallConfidence,
    };

NutritionFacts _$NutritionFactsFromJson(Map<String, dynamic> json) =>
    NutritionFacts(
      servingSize: json['servingSize'] as String? ?? 'N/A',
      valueBasis: json['valueBasis'] as String? ?? 'per serving',
      reasoning: json['reasoning'] == null
          ? null
          : NutritionReasoning.fromJson(
              json['reasoning'] as Map<String, dynamic>),
      nutrientsPer100g: (json['nutrientsPer100g'] as List<dynamic>?)
              ?.map((e) => Nutrient.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      nutrientsPerServing: (json['nutrientsPerServing'] as List<dynamic>?)
              ?.map((e) => Nutrient.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      nutrients: (json['nutrients'] as List<dynamic>?)
              ?.map((e) => Nutrient.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );

Map<String, dynamic> _$NutritionFactsToJson(NutritionFacts instance) =>
    <String, dynamic>{
      'servingSize': instance.servingSize,
      'valueBasis': instance.valueBasis,
      'reasoning': instance.reasoning?.toJson(),
      'nutrientsPer100g':
          instance.nutrientsPer100g.map((e) => e.toJson()).toList(),
      'nutrientsPerServing':
          instance.nutrientsPerServing.map((e) => e.toJson()).toList(),
      'nutrients': instance.nutrients.map((e) => e.toJson()).toList(),
    };

ConsumptionGuide _$ConsumptionGuideFromJson(Map<String, dynamic> json) =>
    ConsumptionGuide(
      recommendedFrequency: json['recommendedFrequency'] as String? ??
          'No recommendation available',
      portionGuidance:
          json['portionGuidance'] as String? ?? 'No guidance available',
      targetAudience: json['targetAudience'] as String? ?? 'General audience',
    );

Map<String, dynamic> _$ConsumptionGuideToJson(ConsumptionGuide instance) =>
    <String, dynamic>{
      'recommendedFrequency': instance.recommendedFrequency,
      'portionGuidance': instance.portionGuidance,
      'targetAudience': instance.targetAudience,
    };

AllergenAlert _$AllergenAlertFromJson(Map<String, dynamic> json) =>
    AllergenAlert(
      containsAllergens: (json['containsAllergens'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      allergenStatement: json['allergenStatement'] as String? ??
          'No allergen information available',
    );

Map<String, dynamic> _$AllergenAlertToJson(AllergenAlert instance) =>
    <String, dynamic>{
      'containsAllergens': instance.containsAllergens,
      'allergenStatement': instance.allergenStatement,
    };
