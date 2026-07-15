from pydantic import BaseModel, Field, validator
from typing import List, Optional, Any
from datetime import datetime

# =======================================================================
# == All Sub-models Translated from Dart                             ==
# =======================================================================

class DetectionStatus(BaseModel):
    ingredientsFound: bool = Field(..., description="Indicates if ingredients were found in the image.")
    nutritionFactsFound: bool = Field(..., description="Indicates if a nutrition facts table was found.")

class ProductIdentity(BaseModel):
    name: str = Field(default='Unknown Product', description="Name of the product.")
    brand: str = Field(default='Unknown Brand', description="Brand of the product.")
    inferredCategory: str = Field(default='Unknown Category', description="AI-inferred category of the product.")

class OverallAssessment(BaseModel):
    overallScore: int = Field(default=0, description="Overall health score from 0-100.")
    letterGrade: str = Field(default='N/A', description="Letter grade equivalent of the score.")
    category: str = Field(default='Unknown', description="Category of the assessment.")
    oneLineSummary: str = Field(default='No summary available', description="A concise summary of the assessment.")
    processingScore: str = Field(default='Unknown', description="Score related to the product's processing level.")

class ComparativeAnalysis(BaseModel):
    purityScore: int = Field(default=0, description="Purity score based on additives and processing.")
    purityGrade: str = Field(default='N/A', description="Letter grade for purity.")
    puritySummary: str = Field(default='No purity analysis available', description="Summary of the purity analysis.")

class HealthContext(BaseModel):
    potentialHealthBenefits: List[str] = Field(default=[], description="List of potential health benefits.")
    potentialHealthRisks: List[str] = Field(default=[], description="List of potential health risks.")

class DetailedAnalysis(BaseModel):
    pros: List[str] = Field(default=[], description="List of positive points about the product.")
    cons: List[str] = Field(default=[], description="List of negative points about the product.")
    redFlags: List[str] = Field(default=[], description="List of critical red flags.")

class IngredientAnalysisItem(BaseModel):
    name: str = Field(default='Unknown Ingredient', description="Name of the ingredient.")
    score: int = Field(default=0, description="Health score for the ingredient.")
    impact: str = Field(default='neutral', description="Health impact (e.g., 'positive', 'negative').")
    category: str = Field(default='Unknown', description="Category of the ingredient.")
    reason: str = Field(default='No analysis available', description="Reasoning for the score and impact.")
    oneLineDescription: str = Field(default='No description available', description="A concise description of the ingredient.")

class Nutrient(BaseModel):
    nutrient: str = Field(default='Unknown Nutrient', description="Name of the nutrient.")
    amount: str = Field(default='N/A', description="Amount of the nutrient as a string to handle various formats like '>1g'.")
    depth: int = Field(default=0, description="Indentation level for hierarchical display.")
    confidence: float = Field(default=1.0, ge=0, le=1, description="Confidence score for the extracted value.")

class NutritionReasoning(BaseModel):
    identifiedColumns: List[str] = Field(default=[])
    chosenPrimaryColumn: str = Field(default='')
    identifiedRows: List[str] = Field(default=[])
    extractionWarnings: List[str] = Field(default=[])
    validationWarnings: List[str] = Field(default=[])
    overallConfidence: float = Field(default=1.0, ge=0, le=1)

class NutritionFacts(BaseModel):
    servingSize: str = Field(default='Not provided', description="Serving size information.")
    valueBasis: str = Field(default='Not available', description="The basis for nutrient values (e.g., 'per serving', 'per 100g').")
    reasoning: Optional[NutritionReasoning] = Field(default_factory=lambda: NutritionReasoning())
    nutrientsPer100g: List[Nutrient] = Field(default=[])
    nutrientsPerServing: List[Nutrient] = Field(default=[])
    nutrients: List[Nutrient] = Field(default=[], description="Legacy field for backward compatibility.")

    @validator('nutrientsPer100g', 'nutrientsPerServing', pre=True)
    def handle_missing_nutrition(cls, v, values):
        """If nutrition facts are not found, ensure arrays are empty"""
        if not v:
            return []
        return v

    @validator('servingSize', pre=True)
    def handle_missing_serving_size(cls, v, values):
        """Provide appropriate message when serving size is not available"""
        if not v or v == 'N/A':
            return 'Not provided - please capture nutrition facts image'
        return v

    @validator('valueBasis', pre=True)
    def handle_missing_value_basis(cls, v, values):
        """Provide appropriate message when value basis is not available"""
        if not v or v == 'per serving':
            return 'Not available - please capture nutrition facts image'
        return v

class ConsumptionGuide(BaseModel):
    recommendedFrequency: str = Field(default='No recommendation available', description="Recommended consumption frequency.")
    portionGuidance: str = Field(default='No guidance available', description="Guidance on portion sizes.")
    targetAudience: str = Field(default='General audience', description="Intended audience for the product.")

class AllergenAlert(BaseModel):
    containsAllergens: List[str] = Field(default=[], description="List of identified allergens.")
    allergenStatement: str = Field(default='No allergen information available', description="The product's allergen statement.")

# =======================================================================
# == Main HealthAnalysis Class Translated from Dart                  ==
# =======================================================================

class HealthAnalysis(BaseModel):
    detectionStatus: Optional[DetectionStatus] = Field(default_factory=lambda: DetectionStatus(ingredientsFound=False, nutritionFactsFound=False))
    productIdentity: ProductIdentity = Field(default_factory=ProductIdentity)
    overallAssessment: OverallAssessment = Field(default_factory=OverallAssessment)
    comparativeAnalysis: Optional[ComparativeAnalysis] = Field(default_factory=ComparativeAnalysis)
    healthContext: Optional[HealthContext] = Field(default_factory=HealthContext)
    detailedAnalysis: DetailedAnalysis = Field(default_factory=DetailedAnalysis)
    ingredientsAnalysis: List[IngredientAnalysisItem] = Field(default=[])
    nutritionFacts: NutritionFacts = Field(default_factory=NutritionFacts)
    consumptionGuide: ConsumptionGuide = Field(default_factory=ConsumptionGuide)
    healthierAlternatives: List[str] = Field(default=[])
    allergenAlert: Optional[AllergenAlert] = Field(default_factory=AllergenAlert)
    savedAt: datetime = Field(default_factory=datetime.now)
    isFavorite: bool = Field(default=False, description="Client-side state, may not be part of the analysis response.")

    @validator('nutritionFacts', pre=True)
    def ensure_nutrition_facts_consistency(cls, v, values):
        """Ensure nutrition facts are consistent with detection status"""
        detection_status = values.get('detectionStatus')
        if detection_status and not detection_status.nutritionFactsFound:
            # If nutrition facts not found, ensure appropriate defaults
            if isinstance(v, dict):
                v['servingSize'] = 'Not provided - please capture nutrition facts image'
                v['valueBasis'] = 'Not available - please capture nutrition facts image'
                v['nutrientsPer100g'] = []
                v['nutrientsPerServing'] = []
                if 'reasoning' in v:
                    v['reasoning']['overallConfidence'] = 0.0
                    v['reasoning']['validationWarnings'] = ['Nutrition facts table not found in image']
        return v

    class Config:
        from_attributes = True