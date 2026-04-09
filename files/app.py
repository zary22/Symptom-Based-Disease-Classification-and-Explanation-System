"""
app.py  –  Health AI Flask API  (Med-BERT Edition)

Stack
-----
  Model       : Bio_ClinicalBERT fine-tuned for disease classification
  Explainability:
    • LIME Text  – per-word contribution to the prediction
    • Attention  – transformer attention-based symptom importance
    • Written XAI – rich plain-English explanation generated here
  Backend     : Flask + flask-cors

Install:
    pip install flask flask-cors transformers torch joblib \
                lime scikit-learn numpy scipy

Run:
    python app.py
"""

import os
import json
import joblib
import numpy as np
import torch
import torch.nn.functional as F
from flask import Flask, request, jsonify
from flask_cors import CORS
from transformers import (
    AutoTokenizer,
    AutoModelForSequenceClassification,
)
import lime
import lime.lime_text

# ── Paths ────────────────────────────────────────────────────────────
BASE_DIR  = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
MODEL_DIR = os.path.join(BASE_DIR, "model")

# ── Flask app ────────────────────────────────────────────────────────
app = Flask(__name__)
CORS(app)

# ── Load Med-BERT model ──────────────────────────────────────────────
DEVICE = torch.device("cuda" if torch.cuda.is_available() else "cpu")
print(f"🔧  Device: {DEVICE}")

MODEL_PATH     = os.path.join(MODEL_DIR, "medbert_disease")
TOKENIZER_PATH = os.path.join(MODEL_DIR, "medbert_tokenizer")

tokenizer = AutoTokenizer.from_pretrained(TOKENIZER_PATH)
model     = AutoModelForSequenceClassification.from_pretrained(MODEL_PATH)
model.to(DEVICE)
model.eval()

# ── Label encoder + symptom list ────────────────────────────────────
encoder      = joblib.load(os.path.join(MODEL_DIR, "label_encoder.pkl"))
symptom_list = joblib.load(os.path.join(MODEL_DIR, "symptom_list.pkl"))

print(f"✅  Med-BERT loaded  |  Classes: {len(encoder.classes_)}")

MAX_LEN = 256


# ── Core helper: symptoms → text ─────────────────────────────────────
def symptoms_to_text(symptoms: list[str]) -> str:
    readable = [s.replace("_", " ").strip() for s in symptoms if s]
    if not readable:
        return "Patient presents with no specific symptoms."
    return "Patient presents with: " + ", ".join(readable) + "."


# ── Core helper: text → probabilities ───────────────────────────────
def predict_proba_from_texts(texts: list[str]) -> np.ndarray:
    """Return (N, num_classes) probability array for LIME."""
    encodings = tokenizer(
        texts,
        max_length  = MAX_LEN,
        padding     = True,
        truncation  = True,
        return_tensors = "pt",
    )
    input_ids      = encodings["input_ids"].to(DEVICE)
    attention_mask = encodings["attention_mask"].to(DEVICE)

    with torch.no_grad():
        logits = model(input_ids=input_ids, attention_mask=attention_mask).logits

    probs = F.softmax(logits, dim=-1).cpu().numpy()
    return probs


# ── Attention-based symptom importance ──────────────────────────────
def get_attention_importance(text: str, symptoms: list[str]) -> dict[str, float]:
    """
    Extract token-level attention weights from the last transformer layer
    and aggregate them by symptom keyword.  Returns {symptom: score}.
    """
    enc = tokenizer(
        text,
        max_length     = MAX_LEN,
        truncation     = True,
        return_tensors = "pt",
    )
    input_ids      = enc["input_ids"].to(DEVICE)
    attention_mask = enc["attention_mask"].to(DEVICE)

    with torch.no_grad():
        outputs = model(
            input_ids      = input_ids,
            attention_mask = attention_mask,
            output_attentions = True,
        )

    # Average over heads and layers → shape (seq_len,)
    # outputs.attentions is a tuple of tensors, one per layer
    all_attentions = torch.stack(outputs.attentions, dim=0)  # (layers, 1, heads, seq, seq)
    avg_attn = all_attentions.mean(dim=(0, 1, 2))[0]        # CLS token's attention, shape (seq,)
    avg_attn = avg_attn.cpu().numpy()

    # Get token strings
    tokens = tokenizer.convert_ids_to_tokens(input_ids[0].cpu().tolist())

    # Map each symptom to the max attention score of any of its sub-tokens
    importance = {}
    for symptom in symptoms:
        keyword_tokens = symptom.replace("_", " ").lower().split()
        max_score = 0.0
        for i, tok in enumerate(tokens):
            tok_clean = tok.replace("##", "").lower()
            if any(kt.startswith(tok_clean) or tok_clean.startswith(kt)
                   for kt in keyword_tokens):
                max_score = max(max_score, float(avg_attn[i]))
        importance[symptom] = max_score

    # Normalize to [0, 1]
    total = sum(importance.values()) or 1.0
    return {k: v / total for k, v in importance.items()}


# ── LIME text explainer ───────────────────────────────────────────────
lime_explainer = lime.lime_text.LimeTextExplainer(class_names=encoder.classes_)


def get_lime_explanation(text: str, pred_class_idx: int, num_features: int = 8) -> dict[str, float]:
    """
    LIME: perturbs the input text and attributes each word's contribution
    to the predicted class.  Returns {word_or_symptom: weight}.
    """
    exp = lime_explainer.explain_instance(
        text,
        predict_proba_from_texts,
        labels      = (pred_class_idx,),
        num_features= num_features,
        num_samples = 300,
    )
    return {feat: float(weight) for feat, weight in exp.as_list(label=pred_class_idx)}


# ── Rich plain-English explanation generator ─────────────────────────
def generate_written_explanation(
    disease: str,
    symptoms: list[str],
    attention_dict: dict[str, float],
    lime_dict: dict[str, float],
    confidence: float,
    doctor: str,
) -> str:
    """
    Produces a 5–7 sentence plain-English explanation covering:
      1. Prediction summary with confidence
      2. Key driving symptoms (from attention)
      3. Supporting symptoms
      4. LIME insight (most influential words)
      5. What SHAP/LIME means in plain language
      6. Recommendation
    """
    # ── Sort by attention importance ──────────────────────────────
    sorted_attn = sorted(attention_dict.items(), key=lambda x: x[1], reverse=True)
    top_attn    = [(s.replace("_", " "), v) for s, v in sorted_attn[:3]]
    supporting  = [s.replace("_", " ") for s, _ in sorted_attn[3:6]]

    # ── Confidence wording ────────────────────────────────────────
    if confidence >= 0.90:
        conf_word  = "very high"
        conf_note  = "The model is strongly confident in this prediction."
    elif confidence >= 0.75:
        conf_word  = "high"
        conf_note  = "The model is quite confident in this result."
    elif confidence >= 0.55:
        conf_word  = "moderate"
        conf_note  = "Please treat this as a preliminary indicator and seek professional advice."
    else:
        conf_word  = "low"
        conf_note  = "Confidence is limited; clinical confirmation is strongly advised."

    # ── Primary symptom sentence ──────────────────────────────────
    if len(top_attn) == 1:
        primary = f"the symptom of {top_attn[0][0]}"
    elif len(top_attn) == 2:
        primary = f"the symptoms of {top_attn[0][0]} and {top_attn[1][0]}"
    else:
        primary = (
            f"the symptoms of {top_attn[0][0]}, {top_attn[1][0]}, "
            f"and {top_attn[2][0]}"
        )

    # ── Supporting symptoms sentence ──────────────────────────────
    support_sentence = ""
    if supporting:
        support_sentence = (
            f"Additional symptoms — {', '.join(supporting)} — "
            f"provided further supporting evidence for this diagnosis. "
        )

    # ── LIME insight (top positive word) ─────────────────────────
    positive_lime = [(w, s) for w, s in lime_dict.items() if s > 0]
    lime_sentence = ""
    if positive_lime:
        top_lime_word = max(positive_lime, key=lambda x: x[1])[0]
        lime_sentence = (
            f"The LIME analysis independently confirmed that the term "
            f"'{top_lime_word}' was the single most influential factor "
            f"in steering the model toward this diagnosis. "
        )

    symptom_count  = len(symptoms)
    symptom_plural = "symptom" if symptom_count == 1 else "symptoms"

    explanation = (
        # 1. Summary
        f"Based on the {symptom_count} {symptom_plural} you reported, "
        f"the Med-BERT AI model predicted {disease} with {conf_word} "
        f"confidence ({confidence * 100:.1f}%). "
        f"{conf_note} "

        # 2. Primary drivers
        f"The prediction was primarily driven by {primary}, which the "
        f"transformer model's attention mechanism identified as the "
        f"strongest clinical signals associated with {disease}. "

        # 3. Supporting
        f"{support_sentence}"

        # 4. LIME
        f"{lime_sentence}"

        # 5. What this means
        f"The attention scores shown in the chart represent how much each "
        f"reported symptom influenced the model's internal reasoning — a "
        f"higher bar means that symptom pushed the prediction more strongly "
        f"toward {disease}, while a lower bar means it had less effect. "
        f"The LIME chart shows per-word contribution to this specific "
        f"prediction: green/positive bars support the diagnosis, "
        f"red/negative bars slightly argue against it. "

        # 6. Recommendation
        f"This is an AI-assisted screening tool. We strongly recommend "
        f"consulting a {doctor} for a proper clinical examination and "
        f"professional confirmation of this result."
    )

    return explanation


# ── Medical advice database ──────────────────────────────────────────
disease_advice = {
    "Fungal infection"           : {"precautions": ["Keep skin clean and dry", "Avoid sharing towels or clothes", "Use antifungal creams"], "doctor": "Dermatologist"},
    "Allergy"                    : {"precautions": ["Avoid allergens like dust and pollen", "Use antihistamines if prescribed", "Keep environment clean"], "doctor": "Allergist"},
    "GERD"                       : {"precautions": ["Avoid spicy and fatty foods", "Eat smaller meals", "Avoid lying down after eating"], "doctor": "Gastroenterologist"},
    "Chronic cholestasis"        : {"precautions": ["Avoid alcohol", "Maintain healthy diet", "Regular liver checkups"], "doctor": "Hepatologist"},
    "Drug Reaction"              : {"precautions": ["Stop the suspected medication", "Consult a doctor immediately", "Avoid self-medication"], "doctor": "General Physician"},
    "Peptic ulcer disease"       : {"precautions": ["Avoid spicy food", "Reduce stress", "Take prescribed medication regularly"], "doctor": "Gastroenterologist"},
    "AIDS"                       : {"precautions": ["Take antiretroviral therapy", "Maintain safe practices", "Regular medical monitoring"], "doctor": "Infectious Disease Specialist"},
    "Diabetes"                   : {"precautions": ["Monitor blood sugar regularly", "Exercise daily", "Maintain a balanced diet"], "doctor": "Endocrinologist"},
    "Gastroenteritis"            : {"precautions": ["Drink plenty of fluids", "Eat light foods", "Maintain hygiene"], "doctor": "General Physician"},
    "Bronchial Asthma"           : {"precautions": ["Avoid allergens and smoke", "Carry inhaler", "Exercise carefully"], "doctor": "Pulmonologist"},
    "Hypertension"               : {"precautions": ["Reduce salt intake", "Exercise regularly", "Manage stress"], "doctor": "Cardiologist"},
    "Migraine"                   : {"precautions": ["Avoid stress", "Maintain regular sleep", "Avoid trigger foods"], "doctor": "Neurologist"},
    "Cervical spondylosis"       : {"precautions": ["Maintain good posture", "Exercise neck muscles", "Avoid prolonged sitting"], "doctor": "Orthopedic Doctor"},
    "Paralysis (brain hemorrhage)": {"precautions": ["Control blood pressure", "Seek immediate medical attention", "Physical rehabilitation therapy"], "doctor": "Neurologist"},
    "Jaundice"                   : {"precautions": ["Drink clean water", "Avoid alcohol", "Take adequate rest"], "doctor": "Hepatologist"},
    "Malaria"                    : {"precautions": ["Use mosquito nets", "Avoid mosquito-prone areas", "Take antimalarial medication"], "doctor": "General Physician"},
    "Chicken pox"                : {"precautions": ["Avoid scratching blisters", "Maintain hygiene", "Take rest"], "doctor": "Dermatologist"},
    "Dengue"                     : {"precautions": ["Avoid mosquito bites", "Drink plenty of fluids", "Monitor platelet count"], "doctor": "General Physician"},
    "Typhoid"                    : {"precautions": ["Drink clean water", "Maintain hygiene", "Take antibiotics as prescribed"], "doctor": "General Physician"},
    "Common Cold"                : {"precautions": ["Drink warm fluids", "Get enough rest", "Maintain hygiene"], "doctor": "General Physician"},
}


# ── Routes ───────────────────────────────────────────────────────────

@app.route("/")
def home():
    return "Health AI — Med-BERT Disease Prediction API ✅"


@app.route("/symptoms", methods=["GET"])
def get_symptoms():
    return jsonify({"symptoms": symptom_list})


@app.route("/predict", methods=["POST"])
def predict():
    data = request.get_json()
    if not data or "symptoms" not in data:
        return jsonify({"error": "Symptoms not provided"}), 400

    symptoms = data["symptoms"]
    if not symptoms:
        return jsonify({"error": "Symptom list is empty"}), 400

    # ── Build natural-language input ──────────────────────────────
    input_text = symptoms_to_text(symptoms)

    # ── Med-BERT prediction ───────────────────────────────────────
    probs     = predict_proba_from_texts([input_text])[0]
    class_idx = int(np.argmax(probs))
    disease   = encoder.inverse_transform([class_idx])[0]
    confidence = float(probs[class_idx])

    # Top-3 alternative predictions
    top3_idx  = np.argsort(probs)[::-1][:3]
    top3      = [
        {"disease": encoder.inverse_transform([i])[0], "confidence": float(probs[i])}
        for i in top3_idx
    ]

    # ── Attention-based symptom importance ────────────────────────
    attention_importance = get_attention_importance(input_text, symptoms)

    # Normalize to look like SHAP values (scale to [0, 0.5] range)
    max_attn = max(attention_importance.values()) or 1.0
    shap_like = {
        sym: round(val / max_attn * 0.5, 4)
        for sym, val in attention_importance.items()
    }

    # ── LIME text explanation ─────────────────────────────────────
    try:
        lime_result = get_lime_explanation(input_text, class_idx)
    except Exception as e:
        print(f"⚠️  LIME failed: {e}")
        lime_result = {}

    # ── Medical advice ────────────────────────────────────────────
    advice = disease_advice.get(
        disease,
        {"precautions": ["Consult a doctor for proper diagnosis"], "doctor": "General Physician"},
    )

    # ── Written explanation ───────────────────────────────────────
    written_explanation = generate_written_explanation(
        disease          = disease,
        symptoms         = symptoms,
        attention_dict   = attention_importance,
        lime_dict        = lime_result,
        confidence       = confidence,
        doctor           = advice["doctor"],
    )

    # ── XAI explanation cards (for the Flutter UI) ─────────────────
    # Build human-readable chart labels for each XAI method
    shap_chart_explanation = {
        "chart_title"      : "Attention-Based Symptom Importance",
        "chart_description": (
            "This bar chart shows how much each symptom contributed to the "
            f"AI's decision to predict {disease}. Taller bars = stronger "
            "influence. These scores come from the Med-BERT model's internal "
            "attention mechanism — the same system the model uses to focus on "
            "clinically relevant words when reading your symptom list."
        ),
        "values"           : shap_like,
    }

    lime_chart_explanation = {
        "chart_title"      : "LIME — Per-Word Contribution",
        "chart_description": (
            "LIME (Local Interpretable Model-agnostic Explanations) works by "
            "slightly modifying your symptom text many times and observing how "
            f"the prediction changes. Positive (green) bars show words that "
            f"pushed the model toward {disease}. Negative (red) bars show words "
            "that slightly reduced confidence in this prediction."
        ),
        "values"           : lime_result,
    }

    # ── Response ──────────────────────────────────────────────────
    return jsonify({
        "predicted_disease"       : disease,
        "confidence"              : confidence,
        "top3_predictions"        : top3,
        "input_text"              : input_text,

        # For the Flutter chart widgets (keys match existing Flutter code)
        "shap_explanation"        : shap_like,
        "lime_explanation"        : lime_result,

        # Rich metadata for the chart description cards
        "shap_chart_explanation"  : shap_chart_explanation,
        "lime_chart_explanation"  : lime_chart_explanation,

        # Medical advice
        "medical_advice"          : advice,

        # Plain-English explanation (already displayed in ResultScreen)
        "written_explanation"     : written_explanation,
    })


# ── Run ───────────────────────────────────────────────────────────────
if __name__ == "__main__":
    app.run(debug=True, port=5000)
