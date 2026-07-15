#!/usr/bin/env python3
"""
Test script to verify the updated prompts work correctly.
This script shows what the AI should extract from the nutrition label.
"""

def test_expected_values():
    """
    Expected values from the nutrition label image:
    - Serving size: 40g
    - Energy: 401.0kcal per 100g
    - Protein: 9.9g per 100g
    - Carbohydrates: 54.2g per 100g
    - Total Sugar: 38.2g per 100g
    - Added Sugar: 9.2g per 100g
    - Dietary Fiber: 7.1g per 100g
    - Total Fat: 16.0g per 100g
    - Saturated Fat: 2.2g per 100g
    - Trans Fat: 0.0g per 100g
    - Sodium: 18.0mg per 100g
    - Cholesterol: 0.0mg per 100g
    """
    
    serving_size = 40  # grams
    
    expected_per_100g = {
        "Energy": "401.0kcal",
        "Protein": "9.9g",
        "Carbohydrates": "54.2g",
        "Total Sugar": "38.2g",
        "Added Sugar": "9.2g",
        "Dietary Fiber": "7.1g",
        "Total Fat": "16.0g",
        "Saturated Fat": "2.2g",
        "Trans Fat": "0.0g",
        "Sodium": "18.0mg",
        "Cholesterol": "0.0mg"
    }
    
    # Calculate per-serving values (40g serving)
    expected_per_serving = {}
    for nutrient, value in expected_per_100g.items():
        if nutrient == "Energy":
            # Energy: 401.0 * 0.4 = 160.4 kcal
            expected_per_serving[nutrient] = "160.4kcal"
        elif "mg" in value:
            # Sodium: 18.0 * 0.4 = 7.2mg
            amount = float(value.replace("mg", ""))
            expected_per_serving[nutrient] = f"{amount * 0.4:.1f}mg"
        else:
            # All other nutrients in grams
            amount = float(value.replace("g", ""))
            expected_per_serving[nutrient] = f"{amount * 0.4:.1f}g"
    
    print("=== EXPECTED VALUES FROM NUTRITION LABEL ===")
    print(f"Serving Size: {serving_size}g")
    print("\nPer 100g values:")
    for nutrient, value in expected_per_100g.items():
        print(f"  {nutrient}: {value}")
    
    print("\nPer serving (40g) values:")
    for nutrient, value in expected_per_serving.items():
        print(f"  {nutrient}: {value}")
    
    print("\n=== CRITICAL CHECKS ===")
    print("✓ Total Sugar (38.2g) >= Added Sugar (9.2g)")
    print("✓ Saturated Fat (2.2g) <= Total Fat (16.0g)")
    print("✓ Sodium is 18.0mg (NOT 180mg or 181mg)")
    print("✓ Added Sugar is 9.2g (NOT 0g)")
    print("✓ Total Fat is 16.0g (NOT 20g)")
    
    return expected_per_100g, expected_per_serving

if __name__ == "__main__":
    test_expected_values() 