import joblib
import pandas as pd
import numpy as np
from flask import Flask, request, jsonify
from flask_cors import CORS
import shap
import lime
import lime.lime_tabular
import os

# ── Path setup ─────────────────────────────────────────────────────
BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MODEL_DIR = os.path.join(BASE_DIR, "model")

app = Flask(__name__)
CORS(app)

# ── Load model files ───────────────────────────────────────────────
model    = joblib.load(os.path.join(MODEL_DIR, "disease_model.pkl"))
encoder  = joblib.load(os.path.join(MODEL_DIR, "label_encoder.pkl"))
symptom_list = joblib.load(os.path.join(MODEL_DIR, "symptom_list.pkl"))

print("✅  Model loaded successfully")

# ── SHAP explainer ─────────────────────────────────────────────────
explainer = shap.TreeExplainer(model)

# ── LIME explainer ─────────────────────────────────────────────────
dummy_data = np.zeros((1, len(symptom_list)))
lime_explainer = lime.lime_tabular.LimeTabularExplainer(
    training_data  = dummy_data,
    feature_names  = symptom_list,
    mode           = "classification",
)

# ── Medical advice database ────────────────────────────────────────
disease_advice = {
    "Fungal infection": {
        "precautions": [
            "Keep skin clean and dry",
            "Avoid sharing towels or clothes",
            "Use antifungal creams",
        ],
        "doctor": "Dermatologist",
    },
    "Allergy": {
        "precautions": [
            "Avoid allergens like dust and pollen",
            "Use antihistamines if prescribed",
            "Keep environment clean",
        ],
        "doctor": "Allergist",
    },
    "GERD": {
        "precautions": [
            "Avoid spicy and fatty foods",
            "Eat smaller meals",
            "Avoid lying down after eating",
        ],
        "doctor": "Gastroenterologist",
    },
    "Chronic cholestasis": {
        "precautions": ["Avoid alcohol", "Maintain healthy diet", "Regular liver checkups"],
        "doctor": "Hepatologist",
    },
    "Drug Reaction": {
        "precautions": [
            "Stop the suspected medication",
            "Consult a doctor immediately",
            "Avoid self-medication",
        ],
        "doctor": "General Physician",
    },
    "Peptic ulcer disease": {
        "precautions": [
            "Avoid spicy food",
            "Reduce stress",
            "Take prescribed medication regularly",
        ],
        "doctor": "Gastroenterologist",
    },
    "AIDS": {
        "precautions": [
            "Take antiretroviral therapy",
            "Maintain safe practices",
            "Regular medical monitoring",
        ],
        "doctor": "Infectious Disease Specialist",
    },
    "Diabetes": {
        "precautions": [
            "Monitor blood sugar regularly",
            "Exercise daily",
            "Maintain a balanced diet",
        ],
        "doctor": "Endocrinologist",
    },
    "Gastroenteritis": {
        "precautions": [
            "Drink plenty of fluids",
            "Eat light foods",
            "Maintain hygiene",
        ],
        "doctor": "General Physician",
    },
    "Bronchial Asthma": {
        "precautions": [
            "Avoid allergens and smoke",
            "Carry inhaler",
            "Exercise carefully",
        ],
        "doctor": "Pulmonologist",
    },
    "Hypertension": {
        "precautions": [
            "Reduce salt intake",
            "Exercise regularly",
            "Manage stress",
        ],
        "doctor": "Cardiologist",
    },
    "Migraine": {
        "precautions": [
            "Avoid stress",
            "Maintain regular sleep",
            "Avoid trigger foods",
        ],
        "doctor": "Neurologist",
    },
    "Cervical spondylosis": {
        "precautions": [
            "Maintain good posture",
            "Exercise neck muscles",
            "Avoid prolonged sitting",
        ],
        "doctor": "Orthopedic Doctor",
    },
    "Paralysis (brain hemorrhage)": {
        "precautions": [
            "Control blood pressure",
            "Seek immediate medical attention",
            "Physical rehabilitation therapy",
        ],
        "doctor": "Neurologist",
    },
    "Jaundice": {
        "precautions": ["Drink clean water", "Avoid alcohol", "Take adequate rest"],
        "doctor": "Hepatologist",
    },
    "Malaria": {
        "precautions": [
            "Use mosquito nets",
            "Avoid mosquito-prone areas",
            "Take antimalarial medication",
        ],
        "doctor": "General Physician",
    },
    "Chicken pox": {
        "precautions": ["Avoid scratching blisters", "Maintain hygiene", "Take rest"],
        "doctor": "Dermatologist",
    },
    "Dengue": {
        "precautions": [
            "Avoid mosquito bites",
            "Drink plenty of fluids",
            "Monitor platelet count",
        ],
        "doctor": "General Physician",
    },
    "Typhoid": {
        "precautions": [
            "Drink clean water",
            "Maintain hygiene",
            "Take antibiotics as prescribed",
        ],
        "doctor": "General Physician",
    },
    "Common Cold": {
        "precautions": ["Drink warm fluids", "Get enough rest", "Maintain hygiene"],
        "doctor": "General Physician",
    },
}


# ── ─────────────────────────────────────────────────────────────────
#    HUMAN-READABLE EXPLANATION GENERATOR
#    Converts SHAP values into plain-English sentences that a
#    non-medical user can easily understand.
# ── ─────────────────────────────────────────────────────────────────

def generate_written_explanation(
    disease: str,
    symptoms: list[str],
    shap_values_dict: dict,
    confidence: float,
    doctor: str,
) -> str:
    """
    Returns a 3-4 sentence plain-English explanation of why
    the model predicted this disease.

    Parameters
    ----------
    disease          : Predicted disease name
    symptoms         : List of symptom strings the user entered
    shap_values_dict : {symptom: shap_value} for the selected symptoms
    confidence       : Prediction probability (0-1)
    doctor           : Recommended specialist
    """

    # 1. Sort symptoms by SHAP absolute importance (most → least)
    sorted_symptoms = sorted(
        shap_values_dict.items(),
        key=lambda x: abs(x[1]),
        reverse=True,
    )

    # 2. Readable symptom labels
    def readable(s: str) -> str:
        return s.replace("_", " ").strip()

    # 3. Confidence wording
    if confidence >= 0.85:
        conf_word = "very high"
    elif confidence >= 0.70:
        conf_word = "high"
    elif confidence >= 0.50:
        conf_word = "moderate"
    else:
        conf_word = "low"

    # 4. Top symptoms sentence
    top_symptoms = [readable(s) for s, _ in sorted_symptoms[:3]]
    if len(top_symptoms) == 1:
        key_part = f"the symptom of {top_symptoms[0]}"
    elif len(top_symptoms) == 2:
        key_part = f"the symptoms of {top_symptoms[0]} and {top_symptoms[1]}"
    else:
        key_part = (
            f"the symptoms of {top_symptoms[0]}, {top_symptoms[1]}, "
            f"and {top_symptoms[2]}"
        )

    # 5. Supporting symptoms sentence (if any additional symptoms)
    supporting = [readable(s) for s, _ in sorted_symptoms[3:6]]
    support_sentence = ""
    if supporting:
        support_sentence = (
            f"Additional symptoms such as {', '.join(supporting)} "
            f"further supported this diagnosis. "
        )

    # 6. Total symptoms count
    symptom_count = len(symptoms)
    symptom_plural = "symptom" if symptom_count == 1 else "symptoms"

    # 7. Build the full explanation
    explanation = (
        f"Based on the {symptom_count} {symptom_plural} you reported, "
        f"the AI model predicted {disease} with {conf_word} confidence "
        f"({confidence * 100:.1f}%). "
        f"The prediction was primarily driven by {key_part}, which are "
        f"strongly associated with {disease} according to the trained model. "
        f"{support_sentence}"
        f"The SHAP (SHapley Additive exPlanations) analysis ranked each symptom "
        f"by how much it pushed the prediction toward {disease}. "
        f"We recommend consulting a {doctor} for a proper clinical examination "
        f"and confirmation of this AI-generated prediction."
    )

    return explanation


# ── Routes ─────────────────────────────────────────────────────────

@app.route("/")
def home():
    return "Disease Prediction API with XAI is running ✅"


@app.route("/symptoms", methods=["GET"])
def get_symptoms():
    return jsonify({"symptoms": symptom_list})


@app.route("/predict", methods=["POST"])
def predict():
    data = request.get_json()

    if not data or "symptoms" not in data:
        return jsonify({"error": "Symptoms not provided"}), 400

    symptoms = data["symptoms"]

    # ── Build input vector ─────────────────────────────────────────
    input_vector = [0] * len(symptom_list)
    for symptom in symptoms:
        if symptom in symptom_list:
            input_vector[symptom_list.index(symptom)] = 1

    input_df = pd.DataFrame([input_vector], columns=symptom_list)

    # ── Model prediction ───────────────────────────────────────────
    prediction    = model.predict(input_df)
    probabilities = model.predict_proba(input_df)
    disease       = encoder.inverse_transform(prediction)[0]
    confidence    = float(np.max(probabilities))

    # ── SHAP explanation ───────────────────────────────────────────
    shap_values = explainer.shap_values(input_df)

    if isinstance(shap_values, list):
        values = np.array(shap_values[0]).flatten()
    else:
        values = np.array(shap_values).flatten()

    shap_result = {}
    for i, value in enumerate(values):
        if i < len(symptom_list) and input_vector[i] == 1:
            shap_result[symptom_list[i]] = float(value)

    # ── LIME explanation ───────────────────────────────────────────
    lime_exp = lime_explainer.explain_instance(
        np.array(input_vector),
        model.predict_proba,
        num_features=5,
    )
    lime_result = {feature: float(weight) for feature, weight in lime_exp.as_list()}

    # ── Medical advice ─────────────────────────────────────────────
    advice = disease_advice.get(
        disease,
        {
            "precautions": ["Consult a doctor for proper diagnosis"],
            "doctor": "General Physician",
        },
    )

    # ── Human-readable written explanation ─────────────────────────
    written_explanation = generate_written_explanation(
        disease      = disease,
        symptoms     = symptoms,
        shap_values_dict = shap_result,
        confidence   = confidence,
        doctor       = advice["doctor"],
    )

    # ── Response ───────────────────────────────────────────────────
    return jsonify({
        "predicted_disease"  : disease,
        "confidence"         : confidence,
        "shap_explanation"   : shap_result,
        "lime_explanation"   : lime_result,
        "medical_advice"     : advice,
        "written_explanation": written_explanation,   # ← NEW FIELD
    })


# ── Run server ─────────────────────────────────────────────────────
if __name__ == "__main__":
    app.run(debug=True)
