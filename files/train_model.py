"""
train_model.py  –  Fine-tune Bio_ClinicalBERT for disease prediction.

Model  : emilyalsentzer/Bio_ClinicalBERT  (HuggingFace)
Task   : Multi-class sequence classification  (41 disease classes)
Input  : Plain-English symptom sentence
         e.g. "Patient presents with: itching, skin rash, nodal skin eruptions"
Output : Predicted disease label + confidence

Install dependencies before running:
    pip install transformers datasets scikit-learn torch pandas joblib

Run:
    python train_model.py
"""

import os
import json
import joblib
import numpy as np
import pandas as pd
import torch
from torch.utils.data import Dataset
from sklearn.preprocessing import LabelEncoder
from sklearn.model_selection import train_test_split
from sklearn.metrics import accuracy_score, classification_report
from transformers import (
    AutoTokenizer,
    AutoModelForSequenceClassification,
    TrainingArguments,
    Trainer,
    EarlyStoppingCallback,
)

# ── Config ──────────────────────────────────────────────────────────
BASE_MODEL    = "emilyalsentzer/Bio_ClinicalBERT"
DATASET_PATH  = "dataset/Training.csv"
OUTPUT_DIR    = "model"
MAX_LEN       = 256
BATCH_SIZE    = 16
EPOCHS        = 10
LEARNING_RATE = 2e-5
SEED          = 42

torch.manual_seed(SEED)
np.random.seed(SEED)

# ── Helpers ─────────────────────────────────────────────────────────

def symptoms_to_text(symptom_list: list[str]) -> str:
    """Convert a list of symptom strings to a natural-language sentence."""
    readable = [s.replace("_", " ").strip() for s in symptom_list if s and s != "nan"]
    if not readable:
        return "Patient presents with no specific symptoms."
    return "Patient presents with: " + ", ".join(readable) + "."


def row_to_text(row: pd.Series, symptom_columns) -> str:
    """Extract symptoms from a CSV row and build the text prompt."""
    symptoms = [
        str(row[col]).strip()
        for col in symptom_columns
        if str(row[col]).strip() not in ("", "nan")
    ]
    return symptoms_to_text(symptoms)


# ── Dataset class ────────────────────────────────────────────────────
class SymptomDataset(Dataset):
    def __init__(self, texts, labels, tokenizer, max_len):
        self.texts     = texts
        self.labels    = labels
        self.tokenizer = tokenizer
        self.max_len   = max_len

    def __len__(self):
        return len(self.texts)

    def __getitem__(self, idx):
        enc = self.tokenizer(
            self.texts[idx],
            max_length    = self.max_len,
            padding       = "max_length",
            truncation    = True,
            return_tensors= "pt",
        )
        return {
            "input_ids"      : enc["input_ids"].squeeze(0),
            "attention_mask" : enc["attention_mask"].squeeze(0),
            "labels"         : torch.tensor(self.labels[idx], dtype=torch.long),
        }


# ── Compute metrics ──────────────────────────────────────────────────
def compute_metrics(eval_pred):
    logits, labels = eval_pred
    preds = np.argmax(logits, axis=-1)
    acc   = accuracy_score(labels, preds)
    return {"accuracy": acc}


# ── Main training pipeline ───────────────────────────────────────────
def main():
    print("=" * 60)
    print("  Health AI  –  Med-BERT Fine-Tuning")
    print("=" * 60)

    # 1. Load dataset
    print("\n[1/6] Loading dataset …")
    df = pd.read_csv(DATASET_PATH).drop_duplicates()
    print(f"      Rows: {len(df)}")

    symptom_columns = [c for c in df.columns if c != "Disease"]

    # 2. Build text + labels
    print("[2/6] Converting symptom rows to text …")
    texts  = [row_to_text(row, symptom_columns) for _, row in df.iterrows()]
    labels_raw = df["Disease"].tolist()

    # 3. Encode labels
    print("[3/6] Encoding disease labels …")
    encoder   = LabelEncoder()
    labels    = encoder.fit_transform(labels_raw).tolist()
    n_classes = len(encoder.classes_)
    print(f"      Classes: {n_classes}")

    # 4. Train / test split
    X_train, X_test, y_train, y_test = train_test_split(
        texts, labels, test_size=0.2, random_state=SEED, stratify=labels
    )
    print(f"      Train: {len(X_train)}  |  Test: {len(X_test)}")

    # 5. Load tokenizer + model
    print(f"\n[4/6] Loading '{BASE_MODEL}' tokenizer & model …")
    tokenizer = AutoTokenizer.from_pretrained(BASE_MODEL)
    model     = AutoModelForSequenceClassification.from_pretrained(
        BASE_MODEL,
        num_labels           = n_classes,
        ignore_mismatched_sizes=True,
    )

    # Save label mappings inside the model config
    model.config.id2label = {i: c for i, c in enumerate(encoder.classes_)}
    model.config.label2id = {c: i for i, c in enumerate(encoder.classes_)}

    # 6. Create HuggingFace datasets
    print("[5/6] Preparing datasets …")
    train_ds = SymptomDataset(X_train, y_train, tokenizer, MAX_LEN)
    test_ds  = SymptomDataset(X_test,  y_test,  tokenizer, MAX_LEN)

    # 7. Training arguments
    training_args = TrainingArguments(
        output_dir                  = os.path.join(OUTPUT_DIR, "checkpoints"),
        num_train_epochs            = EPOCHS,
        per_device_train_batch_size = BATCH_SIZE,
        per_device_eval_batch_size  = BATCH_SIZE,
        learning_rate               = LEARNING_RATE,
        weight_decay                = 0.01,
        warmup_ratio                = 0.1,
        evaluation_strategy         = "epoch",
        save_strategy               = "epoch",
        load_best_model_at_end      = True,
        metric_for_best_model       = "accuracy",
        greater_is_better           = True,
        logging_dir                 = os.path.join(OUTPUT_DIR, "logs"),
        logging_steps               = 50,
        seed                        = SEED,
        fp16                        = torch.cuda.is_available(),
        report_to                   = "none",
    )

    trainer = Trainer(
        model           = model,
        args            = training_args,
        train_dataset   = train_ds,
        eval_dataset    = test_ds,
        compute_metrics = compute_metrics,
        callbacks       = [EarlyStoppingCallback(early_stopping_patience=3)],
    )

    # 8. Train
    print(f"\n[6/6] Fine-tuning {BASE_MODEL} …")
    trainer.train()

    # 9. Evaluate
    print("\n── Evaluation Results ──")
    results = trainer.evaluate()
    print(f"   Test Accuracy : {results['eval_accuracy']:.4f}")

    # Detailed report
    preds_out = trainer.predict(test_ds)
    y_pred    = np.argmax(preds_out.predictions, axis=-1)
    print("\nClassification Report:")
    print(classification_report(y_test, y_pred, target_names=encoder.classes_))

    # 10. Save artifacts
    print("\n── Saving model artifacts ──")
    os.makedirs(OUTPUT_DIR, exist_ok=True)

    # Save HuggingFace model + tokenizer
    model_path     = os.path.join(OUTPUT_DIR, "medbert_disease")
    tokenizer_path = os.path.join(OUTPUT_DIR, "medbert_tokenizer")
    trainer.save_model(model_path)
    tokenizer.save_pretrained(tokenizer_path)

    # Save label encoder (for inverse_transform in the API)
    joblib.dump(encoder, os.path.join(OUTPUT_DIR, "label_encoder.pkl"))

    # Save symptom list (for the /symptoms endpoint)
    all_symptoms = sorted(
        {
            str(df[c].iloc[i]).strip()
            for c in symptom_columns
            for i in range(len(df))
            if str(df[c].iloc[i]).strip() not in ("", "nan")
        }
    )
    joblib.dump(all_symptoms, os.path.join(OUTPUT_DIR, "symptom_list.pkl"))

    # Save metadata for the API
    meta = {
        "base_model"    : BASE_MODEL,
        "num_classes"   : n_classes,
        "max_len"       : MAX_LEN,
        "test_accuracy" : float(results["eval_accuracy"]),
    }
    with open(os.path.join(OUTPUT_DIR, "model_meta.json"), "w") as f:
        json.dump(meta, f, indent=2)

    print(f"\n✅  All artifacts saved to '{OUTPUT_DIR}/'")
    print("   • medbert_disease/      – fine-tuned model weights")
    print("   • medbert_tokenizer/    – tokenizer")
    print("   • label_encoder.pkl     – sklearn LabelEncoder")
    print("   • symptom_list.pkl      – list of all symptoms")
    print("   • model_meta.json       – training metadata")
    print("\nRun  python app.py  to start the API server.")


if __name__ == "__main__":
    main()
