"""Quick test of multiple disease predictions."""
import requests
import json

URL = "http://localhost:8001/predict"

tests = [
    (["chest_pain", "breathlessness", "sweating", "vomiting"], "Heart attack"),
    (["headache", "spinning_movements", "loss_of_balance", "unsteadiness"], "Vertigo"),
    (["high_fever", "chills", "sweating", "headache", "nausea"], "Malaria"),
    (["fatigue", "weight_loss", "restlessness", "irregular_sugar_level"], "Diabetes"),
    (["skin_rash", "joint_pain", "skin_peeling", "silver_like_dusting"], "Psoriasis"),
    (["burning_micturition", "bladder_discomfort", "continuous_feel_of_urine"], "UTI"),
]

print("=" * 70)
print("  Disease Prediction Tests")
print("=" * 70)

passed = 0
for symptoms, expected in tests:
    r = requests.post(URL, json={"symptoms": symptoms})
    data = r.json()
    disease = data["predicted_disease"]
    conf = data["confidence"]
    has_xai = bool(data.get("shap_explanation")) and bool(data.get("lime_explanation"))
    match = "PASS" if expected.lower() in disease.lower() else "CHECK"
    if match == "PASS":
        passed += 1
    print(f"\n  [{match}] Symptoms: {symptoms}")
    print(f"         Expected: {expected}")
    print(f"         Got:      {disease} ({conf:.1%} confidence)")
    print(f"         XAI:      {'Yes' if has_xai else 'No'}")
    top3 = [p["disease"] + " (" + str(round(p["confidence"]*100, 1)) + "%)" for p in data["top_predictions"]]
    print(f"         Top 3:    {top3}")

print(f"\n{'=' * 70}")
print(f"  Results: {passed}/{len(tests)} exact matches")
print(f"{'=' * 70}")
