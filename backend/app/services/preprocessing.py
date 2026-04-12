"""
Preprocessing service — handles dual-format symptom input.

Accepts either:
  1. Symptom list:  ["headache", "fever", "nausea"]
  2. Free text:     "I have a severe headache and high fever"
  3. Both combined

Outputs a cleaned, normalised text string ready for BioBERT tokenisation,
plus a list of matched known symptoms for the response.
"""

from __future__ import annotations

import re
from typing import Dict, List, Optional, Tuple

from app.core.logging_config import get_logger

logger = get_logger("services.preprocessing")

# ── Abbreviation expansion map ─────────────────────────────────────────
ABBREVIATIONS: Dict[str, str] = {
    "temp": "temperature",
    "ha": "headache",
    "sob": "shortness of breath",
    "n/v": "nausea and vomiting",
    "abd": "abdominal",
    "htn": "hypertension",
    "dm": "diabetes",
    "cp": "chest pain",
    "loc": "loss of consciousness",
    "bp": "blood pressure",
}


def clean_text(text: str) -> str:
    """
    Basic text cleaning:
    - lowercase
    - expand common medical abbreviations
    - remove special characters (keep commas, periods, spaces)
    - normalise whitespace
    """
    text = text.lower().strip()

    # Expand abbreviations
    for abbr, full in ABBREVIATIONS.items():
        # word-boundary match to avoid partial replacements
        text = re.sub(rf"\b{re.escape(abbr)}\b", full, text)

    # Remove special characters except commas, periods, hyphens
    text = re.sub(r"[^a-z0-9\s,.\-]", " ", text)

    # Normalise whitespace
    text = re.sub(r"\s+", " ", text).strip()

    return text


def symptoms_list_to_text(symptoms: List[str]) -> str:
    """
    Convert a list of symptom identifiers to a natural-language sentence.

    Example:
        ["headache", "skin_rash", "high_fever"]
        → "Patient presents with: headache, skin rash, high fever."
    """
    readable = []
    for s in symptoms:
        # Convert underscores to spaces and clean
        cleaned = s.replace("_", " ").replace("-", " ").strip().lower()
        if cleaned and cleaned != "nan":
            readable.append(cleaned)

    if not readable:
        return "Patient presents with no specific symptoms."

    return "Patient presents with: " + ", ".join(readable) + "."


def match_symptoms(
    text: str, known_symptoms: List[str]
) -> List[str]:
    """
    Match recognised symptoms from the input text against the known list.

    Returns the list of symptom identifiers that were found in the text.
    """
    text_lower = text.lower()
    matched = []

    for symptom in known_symptoms:
        # Convert symptom id to readable form for matching
        readable = symptom.replace("_", " ").lower()
        if readable in text_lower:
            matched.append(symptom)

    return matched


def preprocess(
    symptoms: Optional[List[str]] = None,
    symptoms_text: Optional[str] = None,
    known_symptoms: Optional[List[str]] = None,
) -> Tuple[str, List[str]]:
    """
    Main preprocessing entry point.

    Parameters
    ----------
    symptoms       : Optional list of symptom identifiers.
    symptoms_text  : Optional free-text symptom description.
    known_symptoms : List of all known symptom identifiers (for matching).

    Returns
    -------
    processed_text   : Cleaned text ready for BioBERT.
    matched_symptoms : List of recognised symptom identifiers.
    """
    parts = []
    all_matched = []

    # ── Process symptom list ───────────────────────────────────────────
    if symptoms:
        list_text = symptoms_list_to_text(symptoms)
        parts.append(list_text)
        # The list symptoms themselves are "matched" directly
        all_matched.extend(symptoms)
        logger.debug(f"Symptom list → '{list_text}'")

    # ── Process free text ──────────────────────────────────────────────
    if symptoms_text:
        cleaned = clean_text(symptoms_text)
        # Wrap in prompt format if not already
        if not cleaned.startswith("patient"):
            cleaned = f"Patient reports: {cleaned}."
        parts.append(cleaned)
        logger.debug(f"Free text → '{cleaned}'")

        # Match against known symptoms
        if known_symptoms:
            text_matched = match_symptoms(cleaned, known_symptoms)
            for s in text_matched:
                if s not in all_matched:
                    all_matched.append(s)

    # ── Combine ────────────────────────────────────────────────────────
    if len(parts) == 2:
        # Both formats provided — merge them
        processed = parts[0].rstrip(".") + ". Additionally, " + parts[1]
    elif parts:
        processed = parts[0]
    else:
        processed = "Patient presents with no specific symptoms."

    # Final clean
    processed = clean_text(processed)

    logger.info(
        f"Preprocessed: {len(all_matched)} symptoms matched, "
        f"text length={len(processed)}"
    )

    return processed, all_matched
