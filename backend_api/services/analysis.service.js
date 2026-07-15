const fetch = require("node-fetch");
const { SYSTEM_PROMPT, ANALYSIS_PROMPT } = require("../prompts");

class AnalysisService {
  constructor() {
    this.endpoint = process.env.AZURE_ENDPOINT;
    this.apiKey = process.env.AZURE_API_KEY;
    this.modelName = process.env.AZURE_MODEL_NAME;
    this.apiVersion = "2025-01-01-preview";

    console.log("\nAzure OpenAI Configuration:");
    console.log("- Endpoint:", this.endpoint);
    console.log("- Model:", this.modelName);
    console.log("- API Version:", this.apiVersion);
    console.log("- API Key Length:", this.apiKey ? this.apiKey.length : 0);

    // Validate configuration
    if (!this.endpoint || !this.apiKey || !this.modelName) {
      console.error("Missing required Azure configuration:");
      if (!this.endpoint) console.error("- AZURE_ENDPOINT is not set");
      if (!this.apiKey) console.error("- AZURE_API_KEY is not set");
      if (!this.modelName) console.error("- AZURE_MODEL_NAME is not set");
      throw new Error("Missing required Azure configuration");
    }

    // Set up the API URL
    this.apiUrl = `${this.endpoint}/openai/deployments/${this.modelName}/chat/completions?api-version=${this.apiVersion}`;
  }

  /**
   * Validates the input images before analysis
   * @param {Array<string>} images Array of base64 encoded images
   * @returns {Object} Validation result
   */
  validateImages(images) {
    if (!Array.isArray(images)) {
      return { valid: false, error: "Images must be provided as an array" };
    }
    if (images.length === 0) {
      return { valid: false, error: "At least one image is required" };
    }
    if (images.some((img) => !img || typeof img !== "string")) {
      return { valid: false, error: "All images must be base64 strings" };
    }
    return { valid: true };
  }

  /**
   * Analyzes food product images using Azure OpenAI API
   * @param {Array<string>} images Array of base64 encoded images
   * @returns {Object} Analysis results
   */
  async analyzeImages(images) {
    try {
      console.log("\n=== 1. ANALYSIS STARTED ===");

      // Start timing for performance metrics
      const startTime = Date.now();

      // Validate input
      const validation = this.validateImages(images);
      if (!validation.valid) {
        console.log("=== 2a. ERROR: Invalid input ===");
        console.log("Validation error:", validation.error);
        return {
          success: false,
          error: validation.error,
          timestamp: new Date().toISOString(),
        };
      }

      console.log("=== 2b. Input validation passed ===");

      // Convert images to the format expected by the API
      const imageContents = images.map((img) => ({
        type: "image_url",
        image_url: {
          url: img.startsWith("data:") ? img : `data:image/jpeg;base64,${img}`,
        },
      }));

      console.log("=== 3. Preparing API request ===");
      console.log("Number of images:", imageContents.length);

      // Prepare the request payload with the new expert-level prompts
      const payload = {
        messages: [
          {
            role: "system",
            content: SYSTEM_PROMPT,
          },
          {
            role: "user",
            content: [
              { type: "text", text: ANALYSIS_PROMPT },
              ...imageContents,
            ],
          },
        ],
        max_completion_tokens: 8192,
      };

      console.log("\n=== 4. Sending request to Azure OpenAI ===");
      console.log("API URL:", this.apiUrl);

      const response = await fetch(this.apiUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "api-key": this.apiKey,
        },
        body: JSON.stringify(payload),
      });

      console.log("\n=== 5. Received response ===");
      console.log("Status:", response.status);
      console.log("Status Text:", response.statusText);

      if (!response.ok) {
        const errorData = await response.text();
        console.log("=== 5a. ERROR: API request failed ===");
        console.log("Error Data:", errorData);
        throw new Error(`Azure API error (${response.status}): ${errorData}`);
      }

      console.log("\n=== 6. Reading response JSON ===");
      const result = await response.json();

      // NEW CHECK: Specifically handle an empty response body from the AI
      if (!result) {
        console.log(
          "=== 6a. ERROR: AI model returned a successful (200 OK) but empty response ==="
        );
        throw new Error(
          "AI model returned an empty response. This commonly occurs on multi-image requests due to content filtering or request size limits on the Azure side."
        );
      }

      console.log("\n=== 7. Parsing response ===");
      console.log("Response structure:", Object.keys(result));

      if (
        !result ||
        !result.choices ||
        !result.choices[0] ||
        !result.choices[0].message
      ) {
        console.log("=== 7a. ERROR: Invalid response structure ===");
        console.log("Raw result:", JSON.stringify(result, null, 2));
        throw new Error("Invalid response structure from Azure OpenAI");
      }

      console.log(
        "Message content type:",
        typeof result.choices[0].message.content
      );
      console.log(
        "Message content length:",
        result.choices[0].message.content
          ? result.choices[0].message.content.length
          : 0
      );

      // Check if content is empty or null
      if (
        !result.choices[0].message.content ||
        result.choices[0].message.content.trim() === ""
      ) {
        console.log("=== 7b. ERROR: AI model returned empty content ===");
        console.log("Full response:", JSON.stringify(result, null, 2));

        // Check for content filtering
        if (result.choices[0].finish_reason === "content_filter") {
          throw new Error(
            "Content was filtered by Azure OpenAI. Try with a different image or reduce image size."
          );
        }

        throw new Error(
          "AI model returned empty content. This may be due to content filtering, model limitations, or request size issues."
        );
      }

      // Parse the content string into a JSON object
      let analysisData;
      try {
        console.log("\n=== 8. Parsing analysis result ===");
        const content = result.choices[0].message.content;
        console.log("Raw AI response:", content);

        // Clean up the content string to extract valid JSON
        // Remove any markdown code blocks if present
        const cleanContent = content
          .replace(/```json\s*/, "")
          .replace(/```\s*$/, "")
          .replace(/^```/, "") // Remove any remaining markdown
          .replace(/```$/, "") // Remove any remaining markdown
          .trim();

        console.log("Cleaned content:", cleanContent);

        try {
          analysisData = JSON.parse(cleanContent);
          console.log("Successfully parsed analysis data");

          // ---- START: Add this bulletproof fix ----
          analysisData = JSON.parse(JSON.stringify(analysisData));
          // ---- END: End of bulletproof fix ----
        } catch (parseError) {
          console.log("Parse failed, trying to extract JSON from text");
          // If parse fails, try to find JSON object within the text
          const jsonMatch = cleanContent.match(/\{[\s\S]*\}/);
          if (jsonMatch) {
            console.log("Found JSON object in text, attempting to parse");
            analysisData = JSON.parse(jsonMatch[0]);
            console.log("Successfully parsed extracted JSON");

            // ---- START: Add this bulletproof fix ----
            analysisData = JSON.parse(JSON.stringify(analysisData));
            // ---- END: End of bulletproof fix ----
          } else {
            console.log("No JSON object found in text");
            throw parseError;
          }
        }

        console.log("Final parsed data structure:", Object.keys(analysisData));
      } catch (parseError) {
        console.log("=== 8a. ERROR: Failed to parse analysis result ===");
        console.error("Parse error:", parseError);
        console.error("Raw content:", result.choices[0].message.content);
        throw new Error(
          "Failed to parse analysis result: " + parseError.message
        );
      }

      // Validate the analysis result structure
      console.log("\n=== 9. Validating analysis result ===");
      const validationResult = this.validateAnalysisResult(analysisData);
      if (!validationResult.valid) {
        console.log("=== 9a. ERROR: Invalid analysis result structure ===");
        console.log("Validation error:", validationResult.error);
        console.log("Validation details:", validationResult.details);
        console.log("Analysis data:", JSON.stringify(analysisData, null, 2));
        return {
          success: false,
          error: "Invalid analysis result structure",
          details: `${validationResult.error}: ${validationResult.details}`,
          timestamp: new Date().toISOString(),
        };
      }

      // NEW: Nutrition data validation and sanity checks
      console.log("\n=== 10. Performing nutrition data validation ===");
      const nutritionValidation = this.validateNutritionData(analysisData);
      if (!nutritionValidation.valid) {
        console.log("=== 10a. WARNING: Nutrition data validation failed ===");
        console.log("Validation warnings:", nutritionValidation.warnings);
        // Add warnings to the analysis data but don't fail the request
        if (
          analysisData.nutritionFacts &&
          analysisData.nutritionFacts.reasoning
        ) {
          analysisData.nutritionFacts.reasoning.validationWarnings =
            nutritionValidation.warnings;
          analysisData.nutritionFacts.reasoning.overallConfidence = Math.min(
            analysisData.nutritionFacts.reasoning.overallConfidence || 1.0,
            0.85 // Increase threshold from 0.7 to be more lenient initially
          );
        }
      }

      // Calculate processing time
      const processingTimeMs = Date.now() - startTime;

      console.log("=== 10. Analysis completed successfully ===");
      console.log(
        `Processing time: ${processingTimeMs}ms (${(
          processingTimeMs / 1000
        ).toFixed(2)}s)`
      );

      const finalResponse = {
        success: true,
        data: analysisData,
        metadata: {
          model: this.modelName,
          images_analyzed: images.length,
          timestamp: new Date().toISOString(),
          processingTimeMs: processingTimeMs,
        },
      };

      console.log("Final response structure:", Object.keys(finalResponse));
      console.log("Response data structure:", Object.keys(finalResponse.data));

      return finalResponse;
    } catch (error) {
      console.error("\n=== ERROR: Analysis failed ===");
      console.error("Error type:", error.constructor.name);
      console.error("Error message:", error.message);
      console.error("Stack trace:", error.stack);

      return {
        success: false,
        error: "An unexpected error occurred",
        details: error.message,
        timestamp: new Date().toISOString(),
      };
    }
  }

  /**
   * Validates the analysis result structure
   * @param {Object} result The analysis result to validate
   * @returns {Object} Validation result with success and error details
   */
  validateAnalysisResult(result) {
    if (!result || typeof result !== "object") {
      return {
        valid: false,
        error: "Result is null or not an object",
        details:
          result === null
            ? "Result is null"
            : `Result is type ${typeof result}`,
      };
    }

    // Required top-level fields for the new data structure
    const requiredFields = [
      "productIdentity",
      "overallAssessment",
      "detailedAnalysis",
      "ingredientsAnalysis",
      "nutritionFacts",
      "consumptionGuide",
      "healthierAlternatives",
    ];

    // Check for required top-level fields
    const missingFields = requiredFields.filter((field) => !(field in result));
    if (missingFields.length > 0) {
      return {
        valid: false,
        error: "Missing required fields",
        details: `Missing fields: ${missingFields.join(", ")}`,
      };
    }

    // Validate productIdentity
    const requiredProductFields = ["name", "brand", "inferredCategory"];
    const missingProductFields = requiredProductFields.filter(
      (field) => !(field in result.productIdentity)
    );
    if (missingProductFields.length > 0) {
      return {
        valid: false,
        error: "Invalid productIdentity",
        details: `Missing product fields: ${missingProductFields.join(", ")}`,
      };
    }

    // Validate overallAssessment
    const requiredAssessmentFields = [
      "overallScore",
      "letterGrade",
      "category",
      "oneLineSummary",
      "processingScore",
    ];
    const missingAssessmentFields = requiredAssessmentFields.filter(
      (field) => !(field in result.overallAssessment)
    );
    if (missingAssessmentFields.length > 0) {
      return {
        valid: false,
        error: "Invalid overallAssessment",
        details: `Missing assessment fields: ${missingAssessmentFields.join(
          ", "
        )}`,
      };
    }

    // Validate detailedAnalysis
    if (
      !Array.isArray(result.detailedAnalysis.pros) ||
      !Array.isArray(result.detailedAnalysis.cons) ||
      !Array.isArray(result.detailedAnalysis.redFlags)
    ) {
      return {
        valid: false,
        error: "Invalid detailedAnalysis",
        details: "pros, cons, and redFlags must be arrays",
      };
    }

    // Validate ingredientsAnalysis
    if (!Array.isArray(result.ingredientsAnalysis)) {
      return {
        valid: false,
        error: "Invalid ingredientsAnalysis",
        details: "ingredientsAnalysis must be an array",
      };
    }

    // Validate healthierAlternatives
    if (!Array.isArray(result.healthierAlternatives)) {
      return {
        valid: false,
        error: "Invalid healthierAlternatives",
        details: "healthierAlternatives must be an array",
      };
    }

    return { valid: true };
  }

  /**
   * Validates nutrition data for logical inconsistencies and suspicious values
   * @param {Object} analysisData The complete analysis data object
   * @returns {Object} Validation result with warnings
   */
  validateNutritionData(analysisData) {
    const warnings = [];
    let isValid = true;

    try {
      const nutritionFacts = analysisData?.nutritionFacts;
      if (!nutritionFacts) {
        return { valid: true, warnings: [] }; // No nutrition data to validate
      }

      // Check both nutrient lists
      const nutrientLists = [];
      if (nutritionFacts.nutrientsPer100g)
        nutrientLists.push({
          name: "per100g",
          nutrients: nutritionFacts.nutrientsPer100g,
        });
      if (nutritionFacts.nutrientsPerServing)
        nutrientLists.push({
          name: "perServing",
          nutrients: nutritionFacts.nutrientsPerServing,
        });
      if (nutritionFacts.nutrients)
        nutrientLists.push({
          name: "legacy",
          nutrients: nutritionFacts.nutrients,
        });

      nutrientLists.forEach(({ name, nutrients }) => {
        if (!Array.isArray(nutrients)) return;

        // Extract values for validation
        const values = this.extractNutrientValues(nutrients);

        // Sanity Check 1: Saturated Fat vs Total Fat
        if (values.saturatedFat && values.totalFat) {
          if (values.saturatedFat > values.totalFat) {
            warnings.push(
              `${name}: Saturated Fat (${values.saturatedFat}g) cannot be greater than Total Fat (${values.totalFat}g)`
            );
            isValid = false;
          }
        }

        // Sanity Check 2: Added Sugars vs Total Sugars
        if (values.addedSugars && values.totalSugars) {
          if (values.addedSugars > values.totalSugars) {
            warnings.push(
              `${name}: Added Sugars (${values.addedSugars}g) cannot be greater than Total Sugars (${values.totalSugars}g)`
            );
            isValid = false;
          }
        }

        // Sanity Check 3: Reasonable calorie ranges
        if (values.energy) {
          if (
            name === "per100g" &&
            (values.energy < 50 || values.energy > 900)
          ) {
            warnings.push(
              `${name}: Energy value (${values.energy}kcal) seems unreasonable for per 100g`
            );
            isValid = false;
          }
          if (
            name === "perServing" &&
            (values.energy < 5 || values.energy > 500)
          ) {
            warnings.push(
              `${name}: Energy value (${values.energy}kcal) seems unreasonable for per serving`
            );
            isValid = false;
          }
        }

        // Sanity Check 4: Check for duplicate nutrients
        const nutrientNames = nutrients
          .map((n) => n.nutrient?.toLowerCase().trim())
          .filter(Boolean);
        const duplicates = nutrientNames.filter(
          (name, index) => nutrientNames.indexOf(name) !== index
        );
        if (duplicates.length > 0) {
          warnings.push(
            `${name}: Duplicate nutrients found: ${duplicates.join(", ")}`
          );
          isValid = false;
        }

        // Sanity Check 5: Confidence score validation
        nutrients.forEach((nutrient, index) => {
          if (nutrient.confidence !== undefined) {
            if (nutrient.confidence < 0 || nutrient.confidence > 1) {
              warnings.push(
                `${name}: Invalid confidence score for ${nutrient.nutrient}: ${nutrient.confidence}`
              );
            } else if (nutrient.confidence < 0.75) {
              // Increased from 0.6
              warnings.push(
                `${name}: Low confidence (${nutrient.confidence}) for ${nutrient.nutrient}`
              );
            }
          }
        });
      });
    } catch (error) {
      warnings.push(`Validation error: ${error.message}`);
      isValid = false;
    }

    return {
      valid: isValid,
      warnings: warnings,
    };
  }

  /**
   * Helper method to extract numeric values from nutrient list for validation
   * @param {Array} nutrients Array of nutrient objects
   * @returns {Object} Extracted numeric values
   */
  extractNutrientValues(nutrients) {
    const values = {};

    nutrients.forEach((nutrient) => {
      const name = nutrient.nutrient?.toLowerCase().trim();
      const amount = nutrient.amount?.toLowerCase().trim();

      if (!name || !amount) return;

      // Extract numeric value from amount string
      const numericMatch = amount.match(/(\d+(?:\.\d+)?)/);
      if (!numericMatch) return;

      const numericValue = parseFloat(numericMatch[1]);

      // Map nutrient names to standardized keys
      if (name.includes("saturated") && name.includes("fat")) {
        values.saturatedFat = numericValue;
      } else if (name.includes("total") && name.includes("fat")) {
        values.totalFat = numericValue;
      } else if (name.includes("added") && name.includes("sugar")) {
        values.addedSugars = numericValue;
      } else if (name.includes("total") && name.includes("sugar")) {
        values.totalSugars = numericValue;
      } else if (name.includes("energy") || name.includes("calorie")) {
        values.energy = numericValue;
      }
    });

    return values;
  }
}

module.exports = { AnalysisService };
