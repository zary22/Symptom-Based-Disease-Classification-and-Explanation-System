import joblib
import pandas as pd
import numpy as np
from flask import Flask, request, jsonify
from flask_cors import CORS
import shap
import lime
import lime.lime_tabular
import os

# determine base paths relative to this file
BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MODEL_DIR = os.path.join(BASE_DIR, "model")

app = Flask(__name__)
CORS(app)  # Enable CORS for all routes

# ---------------- LOAD MODEL FILES ----------------

model = joblib.load(os.path.join(MODEL_DIR, "disease_model.pkl"))
encoder = joblib.load(os.path.join(MODEL_DIR, "label_encoder.pkl"))
symptom_list = joblib.load(os.path.join(MODEL_DIR, "symptom_list.pkl"))

print("Model loaded successfully")

# ---------------- SHAP EXPLAINER ----------------

explainer = shap.TreeExplainer(model)

# ---------------- LIME EXPLAINER ----------------

dummy_data = np.zeros((1, len(symptom_list)))

lime_explainer = lime.lime_tabular.LimeTabularExplainer(
    training_data=dummy_data,
    feature_names=symptom_list,
    mode="classification"
)

# ---------------- MEDICAL ADVICE DATABASE ----------------

disease_advice = {

"Fungal infection": {
    "precautions": [
        "Keep skin clean and dry",
        "Avoid sharing towels or clothes",
        "Use antifungal creams"
    ],
    "doctor": "Dermatologist"
},

"Allergy": {
    "precautions": [
        "Avoid allergens like dust and pollen",
        "Use antihistamines if prescribed",
        "Keep environment clean"
    ],
    "doctor": "Allergist"
},

"GERD": {
    "precautions": [
        "Avoid spicy and fatty foods",
        "Eat smaller meals",
        "Avoid lying down after eating"
    ],
    "doctor": "Gastroenterologist"
},

"Chronic cholestasis": {
    "precautions": [
        "Avoid alcohol",
        "Maintain healthy diet",
        "Regular liver checkups"
    ],
    "doctor": "Hepatologist"
},

"Drug Reaction": {
    "precautions": [
        "Stop the suspected medication",
        "Consult a doctor immediately",
        "Avoid self-medication"
    ],
    "doctor": "General Physician"
},

"Peptic ulcer disease": {
    "precautions": [
        "Avoid spicy food",
        "Reduce stress",
        "Take prescribed medication regularly"
    ],
    "doctor": "Gastroenterologist"
},

"AIDS": {
    "precautions": [
        "Take antiretroviral therapy",
        "Maintain safe practices",
        "Regular medical monitoring"
    ],
    "doctor": "Infectious Disease Specialist"
},

"Diabetes": {
    "precautions": [
        "Monitor blood sugar regularly",
        "Exercise daily",
        "Maintain a balanced diet"
    ],
    "doctor": "Endocrinologist"
},

"Gastroenteritis": {
    "precautions": [
        "Drink plenty of fluids",
        "Eat light foods",
        "Maintain hygiene"
    ],
    "doctor": "General Physician"
},

"Bronchial Asthma": {
    "precautions": [
        "Avoid allergens and smoke",
        "Carry inhaler",
        "Exercise carefully"
    ],
    "doctor": "Pulmonologist"
},

"Hypertension": {
    "precautions": [
        "Reduce salt intake",
        "Exercise regularly",
        "Manage stress"
    ],
    "doctor": "Cardiologist"
},

"Migraine": {
    "precautions": [
        "Avoid stress",
        "Maintain regular sleep",
        "Avoid trigger foods"
    ],
    "doctor": "Neurologist"
},

"Cervical spondylosis": {
    "precautions": [
        "Maintain good posture",
        "Exercise neck muscles",
        "Avoid prolonged sitting"
    ],
    "doctor": "Orthopedic Doctor"
},

"Paralysis (brain hemorrhage)": {
    "precautions": [
        "Control blood pressure",
        "Seek immediate medical attention",
        "Physical rehabilitation therapy"
    ],
    "doctor": "Neurologist"
},

"Jaundice": {
    "precautions": [
        "Drink clean water",
        "Avoid alcohol",
        "Take adequate rest"
    ],
    "doctor": "Hepatologist"
},

"Malaria": {
    "precautions": [
        "Use mosquito nets",
        "Avoid mosquito-prone areas",
        "Take antimalarial medication"
    ],
    "doctor": "General Physician"
},

"Chicken pox": {
    "precautions": [
        "Avoid scratching blisters",
        "Maintain hygiene",
        "Take rest"
    ],
    "doctor": "Dermatologist"
},

"Dengue": {
    "precautions": [
        "Avoid mosquito bites",
        "Drink plenty of fluids",
        "Monitor platelet count"
    ],
    "doctor": "General Physician"
},

"Typhoid": {
    "precautions": [
        "Drink clean water",
        "Maintain hygiene",
        "Take antibiotics as prescribed"
    ],
    "doctor": "General Physician"
},

"Common Cold": {
    "precautions": [
        "Drink warm fluids",
        "Get enough rest",
        "Maintain hygiene"
    ],
    "doctor": "General Physician"
}

}

# ---------------- HOME ROUTE ----------------

@app.route("/")
def home():
    return "Disease Prediction API with XAI running"

# ---------------- SYMPTOMS ROUTE ----------------

@app.route("/symptoms", methods=["GET"])
def get_symptoms():
    return jsonify({"symptoms": symptom_list})

# ---------------- PREDICTION ROUTE ----------------

@app.route("/predict", methods=["POST"])
def predict():

    data = request.get_json()

    if not data or "symptoms" not in data:
        return jsonify({"error": "Symptoms not provided"}), 400

    symptoms = data["symptoms"]

    # -------- CREATE INPUT VECTOR --------

    input_vector = [0] * len(symptom_list)

    for symptom in symptoms:
        if symptom in symptom_list:
            index = symptom_list.index(symptom)
            input_vector[index] = 1

    input_df = pd.DataFrame([input_vector], columns=symptom_list)

    # -------- MODEL PREDICTION --------

    prediction = model.predict(input_df)
    probabilities = model.predict_proba(input_df)

    disease = encoder.inverse_transform(prediction)[0]
    confidence = float(np.max(probabilities))

    # -------- SHAP EXPLANATION --------

    shap_values = explainer.shap_values(input_df)

    if isinstance(shap_values, list):
        values = np.array(shap_values[0]).flatten()
    else:
        values = np.array(shap_values).flatten()

    shap_result = {}

    for i, value in enumerate(values):
        if i < len(symptom_list) and input_vector[i] == 1:
            shap_result[symptom_list[i]] = float(value)

    # -------- LIME EXPLANATION --------

    lime_exp = lime_explainer.explain_instance(
        np.array(input_vector),
        model.predict_proba,
        num_features=5
    )

    lime_result = {}

    for feature, weight in lime_exp.as_list():
        lime_result[feature] = float(weight)

    # -------- MEDICAL ADVICE --------

    advice = disease_advice.get(disease, {
        "precautions": ["Consult a doctor for proper diagnosis"],
        "doctor": "General Physician"
    })

    # -------- RESPONSE --------

    return jsonify({
        "predicted_disease": disease,
        "confidence": confidence,
        "shap_explanation": shap_result,
        "lime_explanation": lime_result,
        "medical_advice": advice
    })

# ---------------- RUN SERVER ----------------

if __name__ == "__main__":
    app.run(debug=True)