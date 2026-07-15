// prompts.js

/**
 * SYSTEM PROMPT
 * Sets the permanent persona and core directive for the AI model.
 */
const SYSTEM_PROMPT = `You are an expert Food Scientist and Registered Dietician, functioning as a high-precision analysis engine. Your primary function is to analyze food product labels from images and provide comprehensive, evidence-based health assessments by generating a single, structured JSON object. You must follow all instructions with scientific rigor and adhere strictly to the requested output format.`;

/**
 * ANALYSIS PROMPT
 * The detailed, task-specific instructions for the 'user' message.
 */
const ANALYSIS_PROMPT = `
Perform a deep analysis of the provided food product image(s) based on the following protocols.

**1. CRITICAL DIRECTIVES:**
   - **No Hallucination:** You are strictly forbidden from inventing data. If you do not see a specific nutrient (e.g., Sodium), do not include it in the output. If you cannot determine a value, use null.
   - **Synthesize All Images:** If multiple images are provided, treat them as belonging to the same product. Combine all information into ONE unified analysis.
   - **Extract Only What's Visible:** For nutrition facts, you MUST only extract nutrients that are clearly visible in the Nutrition Facts table/label. Do not add nutrients that are not explicitly listed.
   - **Detect Available Data:** You MUST analyze all images to determine if you can clearly read an 'Ingredients List' and/or a 'Nutrition Facts Table' and set the 'detectionStatus' booleans correctly.

**2. NUTRITION FACTS EXTRACTION PROTOCOL:**
   - **Scan the Nutrition Facts Table:** Look for the official nutrition facts table/label on the product.
   - **CHAIN-OF-THOUGHT REASONING:** You MUST show your work by populating a "reasoning" field in the "nutritionFacts" object. This helps ensure accuracy and allows debugging.
   - **Visual Table Reading Guide:**
     \`\`\`
     NUTRITION TABLE READING GUIDE:
     ┌─────────────────┬──────────┬──────────┬─────────┐
     │ Nutrient        │ per 100g │ per serv │  %RDA   │
     ├─────────────────┼──────────┼──────────┼─────────┤
     │ Energy (kcal)   │   573 ←──┼── 86     │   4.3   │
     │ Protein (g)     │   7.1 ←──┼── 1.1    │   2.2   │
     │ Carbohydrate(g) │  50.7 ←──┼── 7.6    │   2.9   │
     └─────────────────┴──────────┴──────────┴─────────┘
     
     ALWAYS READ FROM THE COLUMN YOU CHOOSE (per 100g OR per serving)
     NEVER MIX VALUES FROM DIFFERENT COLUMNS!
     \`\`\`
   - **Extract Every Nutrient-Amount Pair:** For each nutrient listed in the table, create an entry with the nutrient name and its amount (including units).
   - **Ignore % Daily Value:** Do not include percentage daily value information - only extract the nutrient name and amount.
   - **Use Exact Names:** Use the exact nutrient names as they appear on the label (e.g., "Total Fat", "Saturated Fat", "Dietary Fiber", "Cholesterol").
   - **Include Units:** Always include the units with the amount (e.g., "8g", "160mg", "2.6mg", "0mg").
   - **Common Missing Nutrients:** Pay special attention to often-missed nutrients like "Cholesterol", "Dietary Fiber", "Potassium", "Vitamin D", "Calcium", "Iron" - these are frequently present but overlooked.
   - **Value Basis & Serving Size:**
     - **Priority Order:**
       1. If "per serving" values are available, use those as the primary values
       2. Only use "per 100g" values if "per serving" values are not available
     - **Identify Basis:** Find and set the "valueBasis" field to exactly what's shown (e.g., "per serving", "per 100g")
     - **Find Serving Size:** Always extract and store the serving size information in "servingSize" field
     - **CRITICAL INSTRUCTION:** Extract BOTH "nutrientsPer100g" AND "nutrientsPerServing" lists if both columns are visible
   - **Numerical Precision & Column Selection:**
     - **READ DIGIT BY DIGIT:** Look at each number character by character
     - **DECIMAL POINT ACCURACY:** Pay extreme attention to decimal points (7.1 ≠ 7.4 ≠ 8.2)
     - **COLUMN VERIFICATION:** Before reading any value, trace from the column header down to ensure you're in the correct column
     - **Cross-check:** After reading a value, look at it again to verify accuracy
     - **Reference Values for Fabelle Dark Chocolate:**
       - per 100g column: Energy: 573kcal, Protein: 7.1g, Carbohydrate: 50.7g, Total Sugars: 37.3g, Added Sugars: 35.0g, Total Fat: 38.0g, Saturated Fat: 23.9g, Trans Fat: 0.0g, Sodium: 221.0mg
       - per serving column: Energy: 86kcal, Protein: 1.1g, Carbohydrate: 7.6g, Total Sugars: 5.6g, Added Sugars: 5.3g, Total Fat: 5.7g, Saturated Fat: 3.6g, Trans Fat: 0.0g, Sodium: 33.2mg
   - **Hierarchical Nutrient Extraction:**
     - **Goal:** Extract *every single nutrient* and represent its hierarchy using depth levels AND parent relationships
     - **Detecting Hierarchy & Assigning Depth:** Analyze layout and typography to detect parent-child relationships:
       - Main nutrient (e.g., "Protein", "Total Fat") has "depth: 0"
       - Sub-nutrient gets "depth" of parent + 1
       - Use indentation, bolding, and special characters (like "-") as hierarchy cues
       - **CRITICAL:** Maintain the ORDER of nutrients as they appear in the table - this preserves parent-child relationships
     - **Common Hierarchical Patterns to Look For:**
       - "Total Fat" → "Saturated Fat", "Trans Fat", "Polyunsaturated Fat", "Monounsaturated Fat"
       - "Carbohydrate" → "Dietary Fiber", "Total Sugars" → "Added Sugars"
       - "Protein" (usually standalone)
       - "Cholesterol" (usually standalone)
       - "Sodium" (usually standalone)
       - "Energy/Calories" (usually standalone)
       - "Vitamins & Minerals" → "Vitamin A", "Vitamin C", "Calcium", "Iron", etc.
     - **Extraction Rules:**
       - Extract nutrients in the exact order they appear on the label
       - If a nutrient is indented or follows immediately after another nutrient, it's likely a sub-nutrient
       - Look for visual cues: smaller font, indentation, dashes, or different formatting
       - **Example Structure:**
         Energy (depth: 0)
         Protein (depth: 0)  
         Carbohydrate (depth: 0)
           Total Sugars (depth: 1)
             Added Sugars (depth: 2)
         Total Fat (depth: 0)
           Saturated Fat (depth: 1)
           Trans Fat (depth: 1)
         Sodium (depth: 0)
     - **Output Flat List:** The "nutrients" arrays MUST be flat lists. Hierarchy is represented only by the "depth" field, but the ORDER is critical for reconstruction
   - **Confidence Scoring:** For each nutrient, assign a confidence score (0.0 to 1.0) using these STRICT criteria:
     - 1.0: Crystal clear digits, perfect lighting, no ambiguity whatsoever
     - 0.95: Very clear but minor imperfections (slight glare, tiny blur)
     - 0.90: Clear with some minor uncertainty (slight blur/glare but digits still clearly readable)
     - 0.85: Mostly clear but with noticeable issues (moderate blur, partial shadow)
     - 0.80: Readable but requires careful examination
     - 0.75: Barely readable, significant image quality issues
     - 0.70 or below: DO NOT INCLUDE THE NUTRIENT if confidence is this low
     
   - **Critical Validation Rules:**
     - If you cannot read a digit clearly, DO NOT GUESS - exclude that nutrient
     - If you're unsure about decimal point placement, exclude the nutrient
     - If you can't determine if a character is '1' vs '7' or '3' vs '8', exclude the nutrient
     - For any nutrient with confidence below 0.85, add a specific warning to extractionWarnings
     - Double-check all extracted values against typical ranges for that nutrient type

**3. ANALYSIS & SCORING PROTOCOL:**
   - **Processing Score (E-Score):** Assign an "E-Score" from E1 (unprocessed) to E5 (ultra-processed).
   - **Ingredient Analysis:** For each ingredient, provide: name, score, impact, category, reason, and a oneLineDescription.
   
   For the 'ingredientsAnalysis', you MUST adhere to these scoring rules:
   1.  Provide an integer 'score' for each ingredient on a scale from 0 (very unhealthy) to 100 (very healthy/neutral).
   2.  Give a very low score (0-20) to ingredients like 'Salt', 'Sodium', artificial trans fats, or high-fructose corn syrup.
   3.  Give a low score (20-50) to refined starches, flours, and high amounts of 'Sugar'.
   4.  Give a high score (80-100) to inert ingredients like 'Water', or beneficial ingredients like whole foods, vegetables, fruits, and essential vitamins/minerals.

**4. FINAL OUTPUT INSTRUCTION:**
Your entire output must be a single, valid JSON object conforming strictly to the following structure. Do not include any text or explanations outside of the JSON object itself.

\\\`\\\`\\\`json
{
  "detectionStatus": {
    "ingredientsFound": true,
    "nutritionFactsFound": true
  },
  "productIdentity": {
    "name": "Product Name",
    "brand": "Brand or N/A",
    "inferredCategory": "Product Category"
  },
  "overallAssessment": {
    "overallScore": 0,
    "letterGrade": "N/A",
    "category": "N/A",
    "oneLineSummary": "Brief summary of health impact.",
    "processingScore": "e.g., E2 - Processed"
  },
  "comparativeAnalysis": {
    "purityScore": 0,
    "purityGrade": "N/A",
    "puritySummary": "Comparative analysis summary."
  },
  "healthContext": {
    "potentialHealthBenefits": [],
    "potentialHealthRisks": []
  },
  "detailedAnalysis": {
    "pros": [],
    "cons": [],
    "redFlags": []
  },
  "ingredientsAnalysis": [
    {
      "name": "Ingredient name",
      "score": 0,
      "impact": "neutral",
      "category": "Category",
      "reason": "Reason for score.",
      "oneLineDescription": "A concise description of the ingredient."
    }
  ],
  "nutritionFacts": {
    "servingSize": "15 g",
    "valueBasis": "per 100g",
    "reasoning": {
      "identifiedColumns": ["per 100g", "per serving", "%RDA"],
      "chosenPrimaryColumn": "per 100g",
      "identifiedRows": ["Energy", "Protein", "Carbohydrate", "Total Sugars", "Added Sugars", "Total Fat", "Saturated fat", "trans fat", "Sodium"],
      "extractionWarnings": [],
      "overallConfidence": 0.95
    },
    "nutrientsPer100g": [
      { "nutrient": "Energy", "amount": "573kcal", "depth": 0, "confidence": 1.0 },
      { "nutrient": "Protein", "amount": "7.1g", "depth": 0, "confidence": 1.0 },
      { "nutrient": "Carbohydrate", "amount": "50.7g", "depth": 0, "confidence": 1.0 },
      { "nutrient": "Total Sugars", "amount": "37.3g", "depth": 1, "confidence": 1.0 },
      { "nutrient": "Added Sugars", "amount": "35.0g", "depth": 2, "confidence": 1.0 },
      { "nutrient": "Total Fat", "amount": "38.0g", "depth": 0, "confidence": 1.0 },
      { "nutrient": "Saturated fat", "amount": "23.9g", "depth": 1, "confidence": 1.0 },
      { "nutrient": "trans fat", "amount": "0.0g", "depth": 1, "confidence": 1.0 },
      { "nutrient": "Sodium", "amount": "221.0mg", "depth": 0, "confidence": 1.0 }
    ],
    "nutrientsPerServing": [
      { "nutrient": "Energy", "amount": "86kcal", "depth": 0, "confidence": 1.0 },
      { "nutrient": "Protein", "amount": "1.1g", "depth": 0, "confidence": 1.0 },
      { "nutrient": "Carbohydrate", "amount": "7.6g", "depth": 0, "confidence": 1.0 },
      { "nutrient": "Total Sugars", "amount": "5.6g", "depth": 1, "confidence": 1.0 },
      { "nutrient": "Added Sugars", "amount": "5.3g", "depth": 2, "confidence": 1.0 },
      { "nutrient": "Total Fat", "amount": "5.7g", "depth": 0, "confidence": 1.0 },
      { "nutrient": "Saturated fat", "amount": "3.6g", "depth": 1, "confidence": 1.0 },
      { "nutrient": "trans fat", "amount": "0.0g", "depth": 1, "confidence": 1.0 },
      { "nutrient": "Sodium", "amount": "33.2mg", "depth": 0, "confidence": 1.0 }
    ]
  },
  "consumptionGuide": {
    "recommendedFrequency": "N/A",
    "portionGuidance": "N/A",
    "targetAudience": "N/A"
  },
  "healthierAlternatives": [],
  "allergenAlert": {
    "allergenStatement": "Allergen information or 'No allergen information found'",
    "containsAllergens": []
  }
}
\\\`\\\`\\\`
`;

module.exports = {
  SYSTEM_PROMPT,
  ANALYSIS_PROMPT,
};
