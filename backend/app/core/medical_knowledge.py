"""
Expanded medical knowledge base — 41 diseases.

Each disease maps to:
  - precautions : list of 3 recommended precautions
  - doctor      : recommended specialist type

Fallback advice is provided for any disease not in the database.
"""

from __future__ import annotations

from typing import Any, Dict


# ── Disease Advice Database ────────────────────────────────────────────

DISEASE_ADVICE: Dict[str, Dict[str, Any]] = {
    # ── Original 20 diseases ───────────────────────────────────────────
    "Fungal infection": {
        "precautions": [
            "Keep skin clean and dry",
            "Avoid sharing towels or clothes",
            "Use antifungal creams as prescribed",
        ],
        "doctor": "Dermatologist",
    },
    "Allergy": {
        "precautions": [
            "Avoid known allergens like dust and pollen",
            "Use antihistamines if prescribed",
            "Keep environment clean and well-ventilated",
        ],
        "doctor": "Allergist",
    },
    "GERD": {
        "precautions": [
            "Avoid spicy and fatty foods",
            "Eat smaller, more frequent meals",
            "Avoid lying down within 2 hours of eating",
        ],
        "doctor": "Gastroenterologist",
    },
    "Chronic cholestasis": {
        "precautions": [
            "Avoid alcohol completely",
            "Maintain a healthy, balanced diet",
            "Schedule regular liver function checkups",
        ],
        "doctor": "Hepatologist",
    },
    "Drug Reaction": {
        "precautions": [
            "Stop the suspected medication immediately",
            "Consult a doctor right away",
            "Avoid self-medication in the future",
        ],
        "doctor": "General Physician",
    },
    "Peptic ulcer diseae": {
        "precautions": [
            "Avoid spicy and acidic food",
            "Reduce stress through relaxation techniques",
            "Take prescribed medication regularly",
        ],
        "doctor": "Gastroenterologist",
    },
    "AIDS": {
        "precautions": [
            "Take antiretroviral therapy consistently",
            "Practice safe hygiene and safe contact",
            "Attend regular medical monitoring appointments",
        ],
        "doctor": "Infectious Disease Specialist",
    },
    "Diabetes ": {
        "precautions": [
            "Monitor blood sugar levels regularly",
            "Exercise for at least 30 minutes daily",
            "Maintain a balanced, low-sugar diet",
        ],
        "doctor": "Endocrinologist",
    },
    "Gastroenteritis": {
        "precautions": [
            "Drink plenty of fluids to stay hydrated",
            "Eat light, bland foods",
            "Maintain strict hand hygiene",
        ],
        "doctor": "General Physician",
    },
    "Bronchial Asthma": {
        "precautions": [
            "Avoid allergens, smoke, and air pollution",
            "Always carry your rescue inhaler",
            "Exercise carefully and warm up properly",
        ],
        "doctor": "Pulmonologist",
    },
    "Hypertension ": {
        "precautions": [
            "Reduce salt and sodium intake",
            "Exercise regularly (at least 150 min/week)",
            "Manage stress through meditation or yoga",
        ],
        "doctor": "Cardiologist",
    },
    "Migraine": {
        "precautions": [
            "Identify and avoid trigger factors",
            "Maintain a consistent sleep schedule",
            "Stay hydrated and manage stress",
        ],
        "doctor": "Neurologist",
    },
    "Cervical spondylosis": {
        "precautions": [
            "Maintain good posture while sitting",
            "Do regular neck strengthening exercises",
            "Avoid prolonged screen time without breaks",
        ],
        "doctor": "Orthopedic Doctor",
    },
    "Paralysis (brain hemorrhage)": {
        "precautions": [
            "Monitor and control blood pressure",
            "Seek immediate emergency medical attention",
            "Follow physical rehabilitation therapy plan",
        ],
        "doctor": "Neurologist",
    },
    "Jaundice": {
        "precautions": [
            "Drink only clean, purified water",
            "Avoid alcohol and fatty foods",
            "Take adequate rest and light meals",
        ],
        "doctor": "Hepatologist",
    },
    "Malaria": {
        "precautions": [
            "Sleep under insecticide-treated mosquito nets",
            "Avoid stagnant water areas",
            "Take antimalarial medication as directed",
        ],
        "doctor": "General Physician",
    },
    "Chicken pox": {
        "precautions": [
            "Avoid scratching blisters to prevent scarring",
            "Maintain personal hygiene",
            "Isolate to prevent spreading and take rest",
        ],
        "doctor": "Dermatologist",
    },
    "Dengue": {
        "precautions": [
            "Use mosquito repellent and protective clothing",
            "Drink plenty of fluids and electrolytes",
            "Monitor platelet count regularly",
        ],
        "doctor": "General Physician",
    },
    "Typhoid": {
        "precautions": [
            "Drink only boiled or purified water",
            "Maintain strict food and hand hygiene",
            "Complete the full course of antibiotics",
        ],
        "doctor": "General Physician",
    },
    "Common Cold": {
        "precautions": [
            "Drink warm fluids like soup and herbal tea",
            "Get sufficient rest and sleep",
            "Wash hands frequently to prevent spread",
        ],
        "doctor": "General Physician",
    },
    # ── Expanded diseases (21-41) ──────────────────────────────────────
    "hepatitis A": {
        "precautions": [
            "Drink only clean, boiled water",
            "Get vaccinated against Hepatitis A",
            "Avoid raw or contaminated food",
        ],
        "doctor": "Hepatologist",
    },
    "Hepatitis B": {
        "precautions": [
            "Get vaccinated and tested regularly",
            "Avoid sharing needles or razors",
            "Practice safe hygiene measures",
        ],
        "doctor": "Hepatologist",
    },
    "Hepatitis C": {
        "precautions": [
            "Get tested and follow antiviral treatment",
            "Avoid alcohol consumption",
            "Never share personal care items",
        ],
        "doctor": "Hepatologist",
    },
    "Hepatitis D": {
        "precautions": [
            "Get Hepatitis B vaccine (protects against D)",
            "Follow antiviral treatment plan",
            "Regular liver function monitoring",
        ],
        "doctor": "Hepatologist",
    },
    "Hepatitis E": {
        "precautions": [
            "Drink clean, purified water only",
            "Maintain proper sanitation and hygiene",
            "Avoid undercooked meat and shellfish",
        ],
        "doctor": "Hepatologist",
    },
    "Alcoholic hepatitis": {
        "precautions": [
            "Stop alcohol consumption immediately",
            "Follow a nutritious, balanced diet",
            "Attend regular liver function tests",
        ],
        "doctor": "Hepatologist",
    },
    "Tuberculosis": {
        "precautions": [
            "Complete the full DOTS treatment course",
            "Cover mouth when coughing or sneezing",
            "Ensure good ventilation in living spaces",
        ],
        "doctor": "Pulmonologist",
    },
    "Pneumonia": {
        "precautions": [
            "Get vaccinated (pneumococcal vaccine)",
            "Practice good respiratory hygiene",
            "Seek prompt medical treatment for infections",
        ],
        "doctor": "Pulmonologist",
    },
    "Dimorphic hemmorhoids(piles)": {
        "precautions": [
            "Eat high-fiber foods to prevent constipation",
            "Drink plenty of water daily",
            "Avoid sitting for prolonged periods",
        ],
        "doctor": "General Surgeon",
    },
    "Heart attack": {
        "precautions": [
            "Call emergency services immediately (911)",
            "Chew aspirin if not allergic",
            "Follow cardiac rehabilitation after treatment",
        ],
        "doctor": "Cardiologist",
    },
    "Varicose veins": {
        "precautions": [
            "Elevate legs when resting",
            "Wear compression stockings",
            "Exercise regularly to improve circulation",
        ],
        "doctor": "Vascular Surgeon",
    },
    "Hypothyroidism": {
        "precautions": [
            "Take thyroid medication consistently",
            "Monitor thyroid levels regularly",
            "Maintain a balanced iodine intake",
        ],
        "doctor": "Endocrinologist",
    },
    "Hyperthyroidism": {
        "precautions": [
            "Take anti-thyroid medication as prescribed",
            "Limit iodine intake in diet",
            "Monitor heart rate and weight changes",
        ],
        "doctor": "Endocrinologist",
    },
    "Hypoglycemia": {
        "precautions": [
            "Keep glucose tablets or juice handy",
            "Eat regular, balanced meals",
            "Monitor blood sugar frequently",
        ],
        "doctor": "Endocrinologist",
    },
    "Osteoarthristis": {
        "precautions": [
            "Maintain a healthy weight to reduce joint stress",
            "Do low-impact exercises like swimming",
            "Use hot/cold therapy for pain relief",
        ],
        "doctor": "Orthopedic Doctor",
    },
    "Arthritis": {
        "precautions": [
            "Stay physically active with gentle exercises",
            "Apply warm compresses to affected joints",
            "Take anti-inflammatory medication as prescribed",
        ],
        "doctor": "Rheumatologist",
    },
    "(vertigo) Paroymsal  Positional Vertigo": {
        "precautions": [
            "Avoid sudden head movements",
            "Practice Epley maneuver as directed",
            "Be cautious when standing up quickly",
        ],
        "doctor": "ENT Specialist",
    },
    "Acne": {
        "precautions": [
            "Keep face clean and avoid touching it",
            "Use non-comedogenic skincare products",
            "Avoid oily and processed foods",
        ],
        "doctor": "Dermatologist",
    },
    "Urinary tract infection": {
        "precautions": [
            "Drink plenty of water throughout the day",
            "Practice good personal hygiene",
            "Complete the prescribed antibiotic course",
        ],
        "doctor": "Urologist",
    },
    "Psoriasis": {
        "precautions": [
            "Keep skin moisturized regularly",
            "Avoid stress and known triggers",
            "Follow prescribed topical treatment",
        ],
        "doctor": "Dermatologist",
    },
    "Impetigo": {
        "precautions": [
            "Keep infected areas clean and covered",
            "Avoid sharing towels and personal items",
            "Complete the antibiotic course prescribed",
        ],
        "doctor": "Dermatologist",
    },
}


# ── Alternate name mappings for fuzzy matching ─────────────────────────

_ALTERNATE_NAMES: Dict[str, str] = {
    "peptic ulcer disease": "Peptic ulcer diseae",
    "diabetes": "Diabetes ",
    "hypertension": "Hypertension ",
    "hepatitis a": "hepatitis A",
    "hemorrhoids": "Dimorphic hemmorhoids(piles)",
    "piles": "Dimorphic hemmorhoids(piles)",
    "vertigo": "(vertigo) Paroymsal  Positional Vertigo",
    "osteoarthritis": "Osteoarthristis",
}


def get_medical_advice(disease: str) -> Dict[str, Any]:
    """
    Look up medical advice for a disease.

    Falls back to generic advice if the disease is not in the database.
    Handles slight name variations through fuzzy matching.
    """
    # Direct match
    if disease in DISEASE_ADVICE:
        return DISEASE_ADVICE[disease]

    # Try case-insensitive match
    disease_lower = disease.lower().strip()
    for key, value in DISEASE_ADVICE.items():
        if key.lower().strip() == disease_lower:
            return value

    # Try alternate names
    if disease_lower in _ALTERNATE_NAMES:
        alt_key = _ALTERNATE_NAMES[disease_lower]
        if alt_key in DISEASE_ADVICE:
            return DISEASE_ADVICE[alt_key]

    # Fallback
    return {
        "precautions": [
            "Consult a qualified doctor for proper diagnosis",
            "Maintain a healthy lifestyle and balanced diet",
            "Monitor your symptoms and seek medical help if they worsen",
        ],
        "doctor": "General Physician",
    }
