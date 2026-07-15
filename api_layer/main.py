import os
import base64
import httpx
import json
import re
from fastapi import FastAPI, UploadFile, File, Form, HTTPException
from dotenv import load_dotenv
from typing import Dict, Any, Optional, List
from models import HealthAnalysis, NutritionFacts, IngredientAnalysisItem
from prompts import get_system_prompt
from pydantic import ValidationError
from tenacity import retry, stop_after_attempt, wait_fixed, retry_if_exception_type
from supabase import create_client, Client
import uuid
import logging

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Load environment variables from .env file
load_dotenv(os.path.join(os.path.dirname(__file__), '.env'))

# --- Configuration ---
AZURE_OPENAI_API_KEY = os.getenv("AZURE_OPENAI_API_KEY")
AZURE_OPENAI_ENDPOINT = os.getenv("AZURE_OPENAI_ENDPOINT")
SUPABASE_URL = os.getenv("SUPABASE_URL")
SUPABASE_SERVICE_KEY = os.getenv("SUPABASE_SERVICE_KEY")
API_VERSION = "2025-01-01-preview"
MODEL_NAME = "o3"

# Print configuration for debugging (without sensitive values)
print("=== Configuration ===")
print(f"AZURE_OPENAI_ENDPOINT: {AZURE_OPENAI_ENDPOINT}")
print(f"SUPABASE_URL: {SUPABASE_URL}")
print(f"API_VERSION: {API_VERSION}")
print(f"MODEL_NAME: {MODEL_NAME}")
print("====================")

# --- Client Initialization ---
app = FastAPI(
    title="Ingredients Analyzer API",
    description="An API to analyze food product images and return a detailed health analysis.",
    version="1.0.0"
)

# Initialize Supabase client only if credentials are provided
supabase: Client | None = None
if SUPABASE_URL and SUPABASE_SERVICE_KEY:
    try:
        supabase = create_client(SUPABASE_URL, SUPABASE_SERVICE_KEY)
        print("Supabase client initialized successfully")
    except Exception as e:
        print(f"Failed to initialize Supabase client: {e}")

# --- Custom Exceptions ---
class ValidationAndParsingError(Exception):
    """Custom exception for when AI response validation fails."""
    pass

# --- Data Validation Functions ---
def validate_nutrition_data(nutrition_facts: NutritionFacts, ingredients: List[IngredientAnalysisItem]) -> List[str]:
    """Cross-validate nutrition facts with ingredients and check for inconsistencies."""
    warnings = []
    
    # Extract ingredient names for cross-referencing
    ingredient_names = [ing.name.lower() for ing in ingredients]
    
    # Check for sugar consistency
    has_sugar_in_ingredients = any('sugar' in name for name in ingredient_names)
    added_sugar_found = False
    total_sugar_found = False
    
    for nutrient in nutrition_facts.nutrientsPer100g:
        if 'added sugar' in nutrient.nutrient.lower():
            added_sugar_found = True
            try:
                sugar_amount = float(nutrient.amount.replace('g', ''))
                if has_sugar_in_ingredients and sugar_amount == 0:
                    warnings.append("Sugar found in ingredients but added sugar shows 0g - possible OCR error")
            except ValueError:
                pass
        elif 'total sugar' in nutrient.nutrient.lower():
            total_sugar_found = True
    
    # Check carbohydrate consistency
    carbs_data = {}
    fiber_data = {}
    sugars_data = {}
    
    for nutrient in nutrition_facts.nutrientsPer100g:
        name = nutrient.nutrient.lower()
        try:
            amount = float(nutrient.amount.replace('g', ''))
            if 'carbohydrate' in name and 'total' in name:
                carbs_data[nutrient.nutrient] = amount
            elif 'fiber' in name or 'fibre' in name:
                fiber_data[nutrient.nutrient] = amount
            elif 'sugar' in name and 'total' in name:
                sugars_data[nutrient.nutrient] = amount
        except ValueError:
            pass
    
    # Validate carbohydrate math
    if carbs_data and fiber_data and sugars_data:
        for carbs_name, carbs_val in carbs_data.items():
            for fiber_name, fiber_val in fiber_data.items():
                for sugar_name, sugar_val in sugars_data.items():
                    calculated = fiber_val + sugar_val
                    if abs(carbs_val - calculated) > 2:  # Allow 2g tolerance
                        warnings.append(f"Carbohydrate math inconsistency: {carbs_val}g total vs {calculated}g (fiber + sugar)")
    
    # Check for reasonable fat values
    for nutrient in nutrition_facts.nutrientsPer100g:
        if 'fat' in nutrient.nutrient.lower() and 'total' in nutrient.nutrient.lower():
            try:
                fat_amount = float(nutrient.amount.replace('g', ''))
                if fat_amount > 50:
                    warnings.append(f"Unusually high fat content: {fat_amount}g per 100g - possible OCR error")
            except ValueError:
                pass
    
    # Check energy consistency
    energy_data = {}
    for nutrient in nutrition_facts.nutrientsPer100g:
        if 'energy' in nutrient.nutrient.lower():
            try:
                energy_val = float(nutrient.amount.replace('kcal', ''))
                energy_data[nutrient.nutrient] = energy_val
            except ValueError:
                pass
    
    # Validate energy against macronutrients
    if energy_data and carbs_data and fiber_data:
        for energy_name, energy_val in energy_data.items():
            for carbs_name, carbs_val in carbs_data.items():
                for fiber_name, fiber_val in fiber_data.items():
                    # Rough calculation: 4 cal/g for carbs, 9 cal/g for fat, 4 cal/g for protein
                    # This is simplified - in reality we'd need protein and fat data too
                    estimated_energy = carbs_val * 4  # Simplified
                    if abs(energy_val - estimated_energy) > 50:  # Allow 50 kcal tolerance
                        warnings.append(f"Energy value {energy_val}kcal seems inconsistent with carbohydrate content")
    
    return warnings

def validate_ingredient_consistency(ingredients: List[IngredientAnalysisItem], nutrition_facts: NutritionFacts) -> List[str]:
    """Validate that ingredients are consistent with nutrition facts."""
    warnings = []
    
    # Check for common ingredients that should have corresponding nutrition data
    ingredient_names = [ing.name.lower() for ing in ingredients]
    
    # Check for salt/sodium consistency
    has_salt = any('salt' in name for name in ingredient_names)
    sodium_found = False
    
    for nutrient in nutrition_facts.nutrientsPer100g:
        if 'sodium' in nutrient.nutrient.lower():
            sodium_found = True
            if has_salt:
                try:
                    sodium_amount = float(nutrient.amount.replace('mg', ''))
                    if sodium_amount == 0:
                        warnings.append("Salt found in ingredients but sodium shows 0mg - possible OCR error")
                except ValueError:
                    pass
    
    # Check for fiber-rich ingredients
    fiber_ingredients = ['fiber', 'fibre', 'bran', 'whole grain', 'whole wheat']
    has_fiber_ingredients = any(any(fiber in name for fiber in fiber_ingredients) for name in ingredient_names)
    fiber_found = False
    
    for nutrient in nutrition_facts.nutrientsPer100g:
        if 'fiber' in nutrient.nutrient.lower() or 'fibre' in nutrient.nutrient.lower():
            fiber_found = True
            if has_fiber_ingredients:
                try:
                    fiber_amount = float(nutrient.amount.replace('g', ''))
                    if fiber_amount < 1:
                        warnings.append("Fiber-rich ingredients found but fiber content is low - possible OCR error")
                except ValueError:
                    pass
    
    return warnings

def calculate_confidence_score(nutrition_facts: NutritionFacts, ingredients: List[IngredientAnalysisItem]) -> float:
    """Calculate overall confidence score based on data quality and consistency."""
    base_confidence = 0.8
    
    # Reduce confidence for validation warnings
    validation_warnings = validate_nutrition_data(nutrition_facts, ingredients)
    ingredient_warnings = validate_ingredient_consistency(ingredients, nutrition_facts)
    
    total_warnings = len(validation_warnings) + len(ingredient_warnings)
    
    # Reduce confidence by 0.1 for each warning, minimum 0.3
    confidence = max(0.3, base_confidence - (total_warnings * 0.1))
    
    # Reduce confidence for low individual nutrient confidence scores
    low_confidence_count = 0
    for nutrient in nutrition_facts.nutrientsPer100g:
        if nutrient.confidence < 0.7:
            low_confidence_count += 1
    
    if low_confidence_count > len(nutrition_facts.nutrientsPer100g) * 0.3:
        confidence *= 0.8
    
    return round(confidence, 2)

# --- Helper Functions & Core Logic ---
async def encode_image(image_file: UploadFile) -> str:
    contents = await image_file.read()
    return base64.b64encode(contents).decode('utf-8')

@retry(
    stop=stop_after_attempt(3),
    wait=wait_fixed(2),
    retry=retry_if_exception_type(ValidationAndParsingError)
)
async def get_validated_analysis(base64_ingredients: str, base64_nutrition: Optional[str] = None) -> HealthAnalysis:
    """Calls the LLM, parses, and validates the response. Retries on validation failure."""
    request_url = f"{AZURE_OPENAI_ENDPOINT}/openai/deployments/{MODEL_NAME}/chat/completions?api-version={API_VERSION}"
    headers = {"Content-Type": "application/json", "api-key": AZURE_OPENAI_API_KEY}

    # Prepare messages based on available images
    messages = [{"role": "system", "content": get_system_prompt()}]

    if base64_nutrition:
        # Two separate images
        logger.info("==> Running in Dual-Image Analysis Mode")
        user_content = [
            {"type": "text", "text": "Two images provided. First image is for ingredients, second is for nutrition facts. Analyze both."},
            {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{base64_ingredients}"}},
            {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{base64_nutrition}"}}
        ]
    else:
        # Single image with both ingredients and nutrition
        logger.info("==> Running in Single-Image Analysis Mode")
        user_content = [
            {"type": "text", "text": "Single image provided. Scan for both ingredients and nutrition facts table. Extract all available data."},
            {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{base64_ingredients}"}}
        ]

    messages.append({"role": "user", "content": user_content})

    payload = {
        "model": MODEL_NAME,
        "messages": messages,
        "max_completion_tokens": 4096,
        "temperature": 1,
    }

    try:
        async with httpx.AsyncClient(timeout=60.0) as client:
            response = await client.post(request_url, headers=headers, json=payload)
            response.raise_for_status()

        ai_response = response.json()
        # Clean up the response content
        json_content_string = ai_response["choices"][0]["message"]["content"].strip()
        if json_content_string.startswith("```json"):
            json_content_string = json_content_string[7:]
        if json_content_string.endswith("```"):
            json_content_string = json_content_string[:-3]
        
        # LOG THE EXACT, CLEANED AI RESPONSE FOR DEBUGGING
        logger.info("=== RAW AI JSON RESPONSE ===")
        logger.info(json_content_string)
        logger.info("=== END RAW AI JSON RESPONSE ===")
        
        data_dict = json.loads(json_content_string)
        
        # Add detailed validation logging
        try:
            validated_data = HealthAnalysis.parse_obj(data_dict)
            
            # Apply cross-validation and update confidence scores
            if validated_data.nutritionFacts and validated_data.ingredientsAnalysis:
                # Calculate validation warnings
                nutrition_warnings = validate_nutrition_data(validated_data.nutritionFacts, validated_data.ingredientsAnalysis)
                ingredient_warnings = validate_ingredient_consistency(validated_data.ingredientsAnalysis, validated_data.nutritionFacts)
                
                # Update nutrition facts reasoning with warnings
                if validated_data.nutritionFacts.reasoning:
                    validated_data.nutritionFacts.reasoning.validationWarnings.extend(nutrition_warnings)
                    validated_data.nutritionFacts.reasoning.validationWarnings.extend(ingredient_warnings)
                    
                    # Recalculate overall confidence
                    validated_data.nutritionFacts.reasoning.overallConfidence = calculate_confidence_score(
                        validated_data.nutritionFacts, validated_data.ingredientsAnalysis
                    )
                
                # Log validation results
                if nutrition_warnings or ingredient_warnings:
                    logger.warning(f"Validation warnings found: {len(nutrition_warnings) + len(ingredient_warnings)}")
                    for warning in nutrition_warnings + ingredient_warnings:
                        logger.warning(f"Validation warning: {warning}")
            
            return validated_data
        except ValidationError as e:
            logger.error(f"Validation error details: {e}")
            logger.error(f"Failed fields: {e.errors()}")
            logger.error(f"Data dict keys: {list(data_dict.keys())}")
            raise ValidationAndParsingError(f"Failed to validate AI response: {e}") from e
        except Exception as e:
            logger.error(f"Unexpected error during validation: {e}")
            raise ValidationAndParsingError(f"Unexpected error during validation: {e}") from e
    except (ValidationError, json.JSONDecodeError, KeyError) as e:
        logger.error(f"Validation or parsing failed: {e}")
        # Log the problematic string to see why parsing failed
        logger.error(f"Problematic JSON string: {json_content_string}")
        raise ValidationAndParsingError(f"Failed to validate or parse AI response: {e}") from e
    except httpx.HTTPStatusError as e:
        logger.error(f"HTTP error from OpenAI API: {e.response.text}")
        raise HTTPException(status_code=e.response.status_code, detail=f"Error from OpenAI API: {e.response.text}")

# --- API Endpoints ---
@app.post("/analyze", response_model=HealthAnalysis)
async def analyze_image(
    user_id: str = Form(...),
    ingredients_image: UploadFile = File(...), 
    nutrition_facts_image: Optional[UploadFile] = File(None)
):
    """
    Receives images and a user ID, gets a validated analysis from the LLM,
    saves it to the database, and then returns the analysis.
    Now supports both single image (with both ingredients and nutrition) and separate images.
    """
    if not all([AZURE_OPENAI_API_KEY, AZURE_OPENAI_ENDPOINT]):
        raise HTTPException(status_code=500, detail="OpenAI configuration is missing.")

    base64_ingredients = await encode_image(ingredients_image)
    base64_nutrition = await encode_image(nutrition_facts_image) if nutrition_facts_image else None
    
    # LOG WHAT IMAGES ARE RECEIVED
    logger.info(f"--- New Analysis Request ---")
    logger.info(f"User ID: {user_id}")
    logger.info(f"Ingredients image received: {ingredients_image.filename or 'None'}")
    logger.info(f"Nutrition facts image received: {nutrition_facts_image.filename if nutrition_facts_image else 'None'}")
    
    try:
        # 1. Get validated analysis from the LLM
        validated_analysis = await get_validated_analysis(base64_ingredients, base64_nutrition)
        
        # 2. Log final detection status for quick debugging
        logger.info(f"Final Detection Status - Ingredients: {validated_analysis.detectionStatus.ingredientsFound}, Nutrition: {validated_analysis.detectionStatus.nutritionFactsFound}")
        
        # 3. Save to database if Supabase is configured
        if supabase is not None:
            try:
                user_uuid = uuid.UUID(user_id)
                analysis_dict = validated_analysis.dict()
                analysis_dict['savedAt'] = validated_analysis.savedAt.isoformat()
                
                db_payload = {"user_id": str(user_uuid), "analysis_data": analysis_dict}
                
                response = supabase.table("analyses").insert(db_payload).execute()
                
                if response.data is None and response.error is not None:
                    logger.error(f"Database insertion failed: {response.error}")
            except Exception as e:
                logger.error(f"Database operation failed: {e}")

        return validated_analysis

    except ValidationAndParsingError as e:
        logger.error(f"AI analysis failed: {e}")
        raise HTTPException(status_code=500, detail=f"Failed to get a valid analysis from the AI: {e}")
    except Exception as e:
        logger.error(f"Unexpected error in /analyze: {str(e)}")
        raise HTTPException(status_code=500, detail=f"An unexpected error occurred: {str(e)}")

@app.get("/")
async def root():
    """A simple root endpoint to confirm the API is running."""
    return {"message": "Welcome to the Ingredients Analyzer API!"}

@app.post("/debug-analyze")
async def debug_analyze(
    user_id: str = Form(...),
    ingredients_image: UploadFile = File(...), 
    nutrition_facts_image: Optional[UploadFile] = File(None)
):
    """Debug endpoint to see raw AI response"""
    if not all([AZURE_OPENAI_API_KEY, AZURE_OPENAI_ENDPOINT]):
        raise HTTPException(status_code=500, detail="OpenAI configuration is missing.")

    base64_ingredients = await encode_image(ingredients_image)
    base64_nutrition = None
    
    if nutrition_facts_image:
        base64_nutrition = await encode_image(nutrition_facts_image)
    
    # Simple prompt for testing
    if base64_nutrition:
        user_content = [
            {"type": "text", "text": "Look at these two images. First has ingredients, second has nutrition facts. Tell me what you see in each image."},
            {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{base64_ingredients}"}},
            {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{base64_nutrition}"}}
        ]
    else:
        user_content = [
            {"type": "text", "text": "Look at this image. Tell me what you see."},
            {"type": "image_url", "image_url": {"url": f"data:image/jpeg;base64,{base64_ingredients}"}}
        ]
    
    request_url = f"{AZURE_OPENAI_ENDPOINT}/openai/deployments/{MODEL_NAME}/chat/completions?api-version={API_VERSION}"
    headers = {"Content-Type": "application/json", "api-key": AZURE_OPENAI_API_KEY}
    
    payload = {
        "model": MODEL_NAME,
        "messages": [
            {"role": "system", "content": "You are a helpful assistant that describes what you see in images."},
            {"role": "user", "content": user_content}
        ],
        "max_completion_tokens": 1000,
        "temperature": 0.1,
    }

    try:
        async with httpx.AsyncClient(timeout=60.0) as client:
            response = await client.post(request_url, headers=headers, json=payload)
            response.raise_for_status()
        
        ai_response = response.json()
        content = ai_response["choices"][0]["message"]["content"]
        
        return {
            "raw_response": content,
            "has_nutrition_image": base64_nutrition is not None,
            "ingredients_image_size": len(base64_ingredients),
            "nutrition_image_size": len(base64_nutrition) if base64_nutrition else 0
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Debug test failed: {str(e)}")