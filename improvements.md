# Ingredients Analyzer: Strategic Improvement Plan

This document outlines a systematic plan to enhance the Ingredients Analyzer application. The primary focus is to resolve the critical nutrition extraction inaccuracies, but the plan also includes significant UI/UX upgrades, backend robustness improvements, and future-proofing the architecture.

---

## Phase 1: Foundational Accuracy - AI Prompt & Backend Overhaul

**Goal:** To achieve a >95% accuracy rate for nutrition data extraction by fundamentally changing our AI interaction model and building a verification layer. This is the highest priority.

### 1.1: Advanced Prompt Engineering (The "Chain-of-Thought" Method)

- **Problem:** The current prompt is too monolithic. The AI tries to do everything at once (find table, identify columns, extract data), leading to confusion.
- **Solution:** We will instruct the AI to show its reasoning by outputting its intermediate findings directly within the final JSON object. This is a more efficient "Chain-of-Thought" approach that avoids multi-turn conversations.
- **Implementation (`backend_api/prompts.js`):**
  1.  **Update JSON Structure:** We will modify the `nutritionFacts` object in the JSON to include a new `reasoning` field.
  2.  **Instruct AI to show its work:** The prompt will ask the AI to populate the `reasoning` field with its findings before it creates the final nutrient list.
      - `"reasoning": { "identifiedColumns": ["per 100g", "per serving"], "chosenColumn": "per 100g", "identifiedRows": ["Energy", "Protein", ...], "warnings": ["Could not read 'trans fat' value clearly."] }`
  3.  **Visual Guidance via ASCII Art:** We will still add a small ASCII diagram in the prompt to visually demonstrate how to select the correct column, reinforcing the instruction.

### 1.2: Backend Validation & Sanity Checks

- **Problem:** The backend blindly trusts the AI's output, even if it's illogical.
- **Solution:** Introduce a validation service that runs after receiving the AI's response.
- **Implementation (`backend_api/services/analysis.service.js`):**
  1.  Create a new `validateAnalysis(analysisData)` function.
  2.  **Sanity Checks:** This function will check for logical impossibilities:
      - Is `Saturated Fat` greater than `Total Fat`?
      - Is `Added Sugars` greater than `Total Sugars`?
      - Are calorie values unreasonably low/high for the product type?
      - Are there any duplicate nutrients?
  3.  **Action on Failure:** If validation fails, the system can either:
      - **Short-term:** Return the data with a "low confidence" flag.
      - **Long-term:** Automatically trigger a second, more specific AI call asking it to review and correct its own work based on the identified error.

### 1.3: Data Confidence Score

- **Problem:** The UI has no way of knowing if a value is a guess or a high-certainty extraction.
- **Solution:** Modify the AI prompt and backend models to include a confidence score for each nutrient.
- **Implementation:**
  1.  **`prompts.js`:** Update the `Nutrient` JSON structure to include `"confidence": 0.95`.
  2.  **`health_analysis.dart`:** Add `final double confidence;` to the `Nutrient` model.

**Definition of Done for Phase 1:** The app can analyze the Fabelle chocolate image and extract all nutrient values from the "per 100g" column with 100% accuracy, including their `depth` and a `confidence` score.

---

## Phase 2: UI/UX Renaissance - Clarity & Interactivity

**Goal:** To transform the results screen from a static display into a beautiful, interactive, and more informative user experience.

### 2.1: Hierarchical & Grouped Nutrition Display

- **Problem:** The current indented list is functional but not visually intuitive.
- **Solution:** Redesign the nutrition table to use modern UI patterns that clearly show data hierarchy.
- **Implementation (`lib/screens/results_screen.dart`):**
  1.  **Replace `ListView` with `ExpansionPanelList`:** Each `depth: 0` nutrient (e.g., "Total Fat") will be a clickable `ExpansionPanel`.
  2.  **Nested Sub-nutrients:** All `depth: 1` and `depth: 2` nutrients (e.g., "Saturated Fat", "Trans Fat") will be items inside their parent panel, revealed on click.
  3.  **Visual Connectors:** Add subtle vertical lines to visually link parent and child nutrients, reinforcing the hierarchical structure.

### 2.2: "Per Serving" vs. "Per 100g" Toggle

- **Problem:** If the AI extracts "per 100g" data, the user can't easily see the "per serving" values, which are more practical for portion control.
- **Solution:** Create a UI toggle that allows the user to switch between the two views seamlessly, managed by a clean state management approach.
- **Implementation:**
  1.  **`prompts.js`:** Instruct the AI to extract **both** `"nutrientsPer100g"` and `"nutrientsPerServing"` lists if available within the `nutritionFacts` object.
  2.  **State Management (`AnalysisProvider`):** Add a state variable to the provider, e.g., `NutritionViewMode viewMode = NutritionViewMode.perServing;`, and a method to toggle it.
  3.  **UI (`results_screen.dart`):**
      - Add a `CupertinoSlidingSegmentedControl` at the top of the nutrition tab. Its value will be bound to the `viewMode` in the provider.
      - The `ListView` of nutrients will reactively build its items from either the `nutrientsPer100g` or `nutrientsPerServing` list based on the provider's `viewMode`. This keeps the UI logic clean and declarative.

### 2.3: Displaying Data Confidence

- **Problem:** The user has no idea if the displayed data is trustworthy.
- **Solution:** Use the `confidence` score from Phase 1 to provide visual feedback.
- **Implementation (`lib/screens/results_screen.dart`):**
  - Next to each nutrient `amount`, display a small colored dot:
    - **Green:** Confidence > 90% (High)
    - **Yellow:** Confidence 70-90% (Medium)
    - **Red:** Confidence < 70% (Low - potential error)
  - A tooltip on the dot can explain what the confidence level means.

**Definition of Done for Phase 2:** The nutrition tab on the results screen is fully interactive, allowing users to expand/collapse nutrient groups and toggle between "per serving" and "per 100g" views. Confidence indicators are present.

---

## Phase 3: The Feedback Loop - User-Assisted Correction

**Goal:** To empower users to fix an incorrect analysis on the spot and to create a data pipeline for future AI model fine-tuning.

### 3.1: Editable Analysis UI

- **Problem:** A user who spots an error is currently helpless.
- **Solution:** Allow users to correct the data directly in the app.
- **Implementation:**
  1.  **`results_screen.dart`:** Add an "Edit" or "Correct" icon button. When tapped, the nutrition list items transform into `TextFormField`s, pre-filled with the extracted data.
  2.  **`AnalysisProvider`:** Add a method `updateLocalAnalysis(updatedNutrients)` that modifies the state of the `_lastAnalysis` object.
  3.  **"Save Correction" Button:** This button will trigger the backend submission process.

### 3.2: Backend for Storing Corrections

- **Problem:** We have no way to capture user corrections.
- **Solution:** Create a new database table and service endpoint to store corrections.
- **Implementation:**
  1.  **Supabase Schema:** Create a new table named `analysis_corrections` with columns: `id`, `analysis_id`, `original_data (jsonb)`, `corrected_data (jsonb)`, `user_id`, `created_at`.
  2.  **`database_service.dart`:** Add a method `saveCorrection(analysisId, original, corrected)`.
  3.  **UI Flow:** After a user saves a correction, the app will:
      - Update its local state to show the corrected data.
      - Save the corrected analysis to the user's history (overwriting the incorrect one).
      - Silently submit the `original_data` vs. `corrected_data` to the new `analysis_corrections` table for future review.

**Definition of Done for Phase 3:** A user can find an error on the results screen, tap an "Edit" button, correct the numerical values, save the changes, and see the corrected data reflected immediately. The correction is logged in the database.

---

## Phase 4: Systemic Robustness & Maintenance

**Goal:** To implement architectural improvements that make the app more resilient and easier to maintain.

### 4.1: API Retry Mechanism

- **Problem:** A temporary network glitch during a long AI call will cause the entire analysis to fail.
- **Solution:** Implement an automatic retry policy for API calls.
- **Implementation (`lib/services/api_service.dart`):**
  - Use a package like `retry` to wrap the `http.post` call in `analyzeImages`.
  - Configure it to retry up to 3 times with exponential backoff, but only on specific network-related error codes (e.g., 502, 503, timeout).

### 4.2: Create a `CHANGELOG.md`

- **Problem:** It's hard to track what has been improved and when.
- **Solution:** Create and maintain a changelog file.
- **Implementation:**
  - Create a `CHANGELOG.md` in the project root.
  - Document the completion of each phase of this improvement plan in the changelog.

**Definition of Done for Phase 4:** The app is more resilient to network failures, and a formal process for tracking changes is established.

This systematic plan provides a clear roadmap to not only fix the immediate issue but also to elevate the application to a new level of accuracy, usability, and professionalism.
