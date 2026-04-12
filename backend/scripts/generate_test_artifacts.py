"""
Quickly generates the model artifacts without training, just for API testing.
Downloads Bio_ClinicalBERT and generates the necessary JSON files.
"""

import json
import os
import pandas as pd
from transformers import AutoModelForSequenceClassification, AutoTokenizer
from sklearn.preprocessing import LabelEncoder

BASE_MODEL = "emilyalsentzer/Bio_ClinicalBERT"
DATASET_PATH = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "dataset", "Training.csv"))
OUTPUT_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "model", "biobert_finetuned"))

def main():
    print("Generating test artifacts...")
    os.makedirs(OUTPUT_DIR, exist_ok=True)
    
    # 1. Load labels & symptoms from dataset
    df = pd.read_csv(DATASET_PATH).drop_duplicates()
    label_col = "prognosis" if "prognosis" in df.columns else "Disease"
    symptom_columns = [c for c in df.columns if c != label_col]
    
    encoder = LabelEncoder()
    encoder.fit(df[label_col])
    n_classes = len(encoder.classes_)
    
    # 2. Download untrained model
    tokenizer = AutoTokenizer.from_pretrained(BASE_MODEL)
    model = AutoModelForSequenceClassification.from_pretrained(BASE_MODEL, num_labels=n_classes, ignore_mismatched_sizes=True)
    
    model.config.id2label = {i: c for i, c in enumerate(encoder.classes_)}
    model.config.label2id = {c: i for i, c in enumerate(encoder.classes_)}
    
    # 3. Save model
    model.save_pretrained(OUTPUT_DIR)
    tokenizer.save_pretrained(OUTPUT_DIR)
    
    # 4. Save JSONs
    label_mapping = {
        "id2label": {str(i): c for i, c in enumerate(encoder.classes_)},
        "label2id": {c: i for i, c in enumerate(encoder.classes_)},
        "num_classes": n_classes,
    }
    with open(os.path.join(OUTPUT_DIR, "label_mapping.json"), "w") as f:
        json.dump(label_mapping, f, indent=2)
        
    all_symptoms = sorted({str(df[c].iloc[i]).strip() for c in symptom_columns for i in range(len(df)) if str(df[c].iloc[i]).strip() not in ("", "nan", "0", "0.0")})
    with open(os.path.join(OUTPUT_DIR, "symptom_list.json"), "w") as f:
        json.dump(all_symptoms, f, indent=2)
        
    meta = {"base_model": BASE_MODEL, "num_classes": n_classes, "max_len": 256}
    with open(os.path.join(OUTPUT_DIR, "training_report.json"), "w") as f:
        json.dump(meta, f, indent=2)
        
    print(f"Done! Test artifacts saved to {OUTPUT_DIR}")

if __name__ == "__main__":
    main()
