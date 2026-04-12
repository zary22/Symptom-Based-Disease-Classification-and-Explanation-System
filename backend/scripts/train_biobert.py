"""
train_biobert.py — One-time fine-tuning of Bio_ClinicalBERT for disease prediction.

Model  : emilyalsentzer/Bio_ClinicalBERT (HuggingFace)
Task   : Multi-class sequence classification (41 disease classes)
Input  : Natural-language symptom sentence
         e.g. "Patient presents with: itching, skin rash, nodal skin eruptions"
Output : Predicted disease label + confidence

Usage:
    cd backend_v2
    python scripts/train_biobert.py

This script only needs to run ONCE.  After training the model is saved
to  ../model/biobert_finetuned/  and the backend loads it for inference.
"""

from __future__ import annotations

import json
import os
import sys
import time

import numpy as np
import pandas as pd
import torch
from sklearn.metrics import accuracy_score, classification_report, f1_score
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder
from torch.utils.data import Dataset
from transformers import (
    AutoModelForSequenceClassification,
    AutoTokenizer,
    EarlyStoppingCallback,
    Trainer,
    TrainingArguments,
)

# ── Configuration ───────────────────────────────────────────────────────
BASE_MODEL = "emilyalsentzer/Bio_ClinicalBERT"
DATASET_PATH = os.path.join(
    os.path.dirname(__file__), "..", "..", "dataset", "Training.csv"
)
OUTPUT_DIR = os.path.join(os.path.dirname(__file__), "..", "model", "biobert_finetuned")
CHECKPOINT_DIR = os.path.join(
    os.path.dirname(__file__), "..", "model", "training_checkpoints"
)
LOG_DIR = os.path.join(os.path.dirname(__file__), "..", "model", "training_logs")

MAX_LEN = 48
BATCH_SIZE = 16
EPOCHS = 3
LEARNING_RATE = 2e-5
WEIGHT_DECAY = 0.01
WARMUP_RATIO = 0.1
SEED = 42
TEST_SIZE = 0.2

torch.manual_seed(SEED)
np.random.seed(SEED)


# ── Helpers ─────────────────────────────────────────────────────────────


def symptoms_to_text(symptom_list: list[str]) -> str:
    """Convert a list of symptom strings to a natural-language sentence."""
    readable = [s.replace("_", " ").strip() for s in symptom_list if s and s != "nan"]
    if not readable:
        return "Patient presents with no specific symptoms."
    return "Patient presents with: " + ", ".join(readable) + "."


def row_to_text(row: pd.Series, symptom_columns: list[str]) -> str:
    """Extract active symptoms from a CSV row and build the text prompt."""
    symptoms = [
        str(row[col]).strip()
        for col in symptom_columns
        if str(row[col]).strip() not in ("", "nan", "0", "0.0")
    ]
    return symptoms_to_text(symptoms)


# ── PyTorch Dataset ─────────────────────────────────────────────────────


class SymptomDataset(Dataset):
    """
    Wraps tokenized symptom texts + integer labels as a PyTorch Dataset
    compatible with HuggingFace Trainer.
    """

    def __init__(
        self,
        texts: list[str],
        labels: list[int],
        tokenizer: AutoTokenizer,
        max_len: int,
    ):
        self.texts = texts
        self.labels = labels
        self.tokenizer = tokenizer
        self.max_len = max_len

    def __len__(self) -> int:
        return len(self.texts)

    def __getitem__(self, idx: int) -> dict:
        enc = self.tokenizer(
            self.texts[idx],
            max_length=self.max_len,
            padding="max_length",
            truncation=True,
            return_tensors="pt",
        )
        return {
            "input_ids": enc["input_ids"].squeeze(0),
            "attention_mask": enc["attention_mask"].squeeze(0),
            "labels": torch.tensor(self.labels[idx], dtype=torch.long),
        }


# ── Metrics callback ───────────────────────────────────────────────────


def compute_metrics(eval_pred):
    """Compute accuracy and macro-F1 for the Trainer."""
    logits, labels = eval_pred
    preds = np.argmax(logits, axis=-1)
    return {
        "accuracy": accuracy_score(labels, preds),
        "f1_macro": f1_score(labels, preds, average="macro", zero_division=0),
    }


# ── Main training pipeline ─────────────────────────────────────────────


def main() -> None:
    start = time.time()

    print("=" * 64)
    print("  Health AI  -  Bio_ClinicalBERT Fine-Tuning")
    print("=" * 64)

    # ────────────────────────────────────────────────────────────────────
    # 1.  Load and inspect dataset
    # ────────────────────────────────────────────────────────────────────
    print("\n[1/7]  Loading dataset …")
    dataset_path = os.path.abspath(DATASET_PATH)
    if not os.path.exists(dataset_path):
        print(f"  [FAIL]  Dataset not found: {dataset_path}")
        sys.exit(1)

    df = pd.read_csv(dataset_path).drop_duplicates()
    print(f"       Rows : {len(df)}")

    # Identify symptom columns (everything except the label)
    label_col = "prognosis" if "prognosis" in df.columns else "Disease"
    symptom_columns = [c for c in df.columns if c != label_col]
    print(f"       Label: '{label_col}'")
    print(f"       Symptom columns: {len(symptom_columns)}")

    # ────────────────────────────────────────────────────────────────────
    # 2.  Convert rows → text
    # ────────────────────────────────────────────────────────────────────
    print("[2/7]  Converting symptom rows to text …")
    texts = [row_to_text(row, symptom_columns) for _, row in df.iterrows()]
    print(f"       Example: {texts[0][:80]}…")

    # ────────────────────────────────────────────────────────────────────
    # 3.  Encode labels
    # ────────────────────────────────────────────────────────────────────
    print("[3/7]  Encoding disease labels …")
    encoder = LabelEncoder()
    labels = encoder.fit_transform(df[label_col]).tolist()
    n_classes = len(encoder.classes_)
    print(f"       Classes: {n_classes}")
    for i, cls in enumerate(encoder.classes_):
        count = labels.count(i)
        print(f"         {i:2d}. {cls} ({count} samples)")

    # ────────────────────────────────────────────────────────────────────
    # 4.  Train / Validation / Test split
    # ────────────────────────────────────────────────────────────────────
    print("[4/7]  Splitting data …")
    X_train, X_test, y_train, y_test = train_test_split(
        texts, labels, test_size=TEST_SIZE, random_state=SEED, stratify=labels
    )
    print(f"       Train : {len(X_train)}")
    print(f"       Test  : {len(X_test)}")

    # ────────────────────────────────────────────────────────────────────
    # 5.  Load tokenizer + model
    # ────────────────────────────────────────────────────────────────────
    print(f"\n[5/7]  Loading '{BASE_MODEL}' …")
    tokenizer = AutoTokenizer.from_pretrained(BASE_MODEL)
    model = AutoModelForSequenceClassification.from_pretrained(
        BASE_MODEL,
        num_labels=n_classes,
        ignore_mismatched_sizes=True,
    )

    # Embed label mappings in the model config
    model.config.id2label = {i: c for i, c in enumerate(encoder.classes_)}
    model.config.label2id = {c: i for i, c in enumerate(encoder.classes_)}
    print("       [OK]  Model + tokenizer loaded")

    # ────────────────────────────────────────────────────────────────────
    # 6.  Create PyTorch datasets
    # ────────────────────────────────────────────────────────────────────
    print("[6/7]  Preparing datasets …")
    train_ds = SymptomDataset(X_train, y_train, tokenizer, MAX_LEN)
    test_ds = SymptomDataset(X_test, y_test, tokenizer, MAX_LEN)

    # ────────────────────────────────────────────────────────────────────
    # 7.  Fine-tune
    # ────────────────────────────────────────────────────────────────────
    print(f"\n[7/7]  Fine-tuning for {EPOCHS} epochs …\n")

    os.makedirs(CHECKPOINT_DIR, exist_ok=True)
    os.makedirs(LOG_DIR, exist_ok=True)

    training_args = TrainingArguments(
        output_dir=CHECKPOINT_DIR,
        num_train_epochs=EPOCHS,
        per_device_train_batch_size=BATCH_SIZE,
        per_device_eval_batch_size=BATCH_SIZE,
        learning_rate=LEARNING_RATE,
        weight_decay=WEIGHT_DECAY,
        warmup_ratio=WARMUP_RATIO,
        eval_strategy="epoch",
        save_strategy="epoch",
        load_best_model_at_end=True,
        metric_for_best_model="f1_macro",
        greater_is_better=True,
        logging_dir=LOG_DIR,
        logging_steps=50,
        seed=SEED,
        fp16=torch.cuda.is_available(),
        report_to="none",
        save_total_limit=2,
    )

    trainer = Trainer(
        model=model,
        args=training_args,
        train_dataset=train_ds,
        eval_dataset=test_ds,
        compute_metrics=compute_metrics,
        callbacks=[EarlyStoppingCallback(early_stopping_patience=3)],
    )

    trainer.train()

    # ────────────────────────────────────────────────────────────────────
    #  Evaluate
    # ────────────────────────────────────────────────────────────────────
    print("\n" + "-" * 50)
    print("  Evaluation Results")
    print("-" * 50)
    results = trainer.evaluate()
    print(f"  Accuracy  : {results['eval_accuracy']:.4f}")
    print(f"  F1 (macro): {results['eval_f1_macro']:.4f}")

    preds_out = trainer.predict(test_ds)
    y_pred = np.argmax(preds_out.predictions, axis=-1)
    print("\nClassification Report:\n")
    print(classification_report(y_test, y_pred, target_names=encoder.classes_))

    # ────────────────────────────────────────────────────────────────────
    #  Save artifacts
    # ────────────────────────────────────────────────────────────────────
    print("\n" + "-" * 50)
    print("  Saving Model Artifacts")
    print("-" * 50)

    os.makedirs(OUTPUT_DIR, exist_ok=True)

    # a) Model weights + config
    trainer.save_model(OUTPUT_DIR)
    print(f"  [OK]  Model saved to {OUTPUT_DIR}/")

    # b) Tokenizer
    tokenizer.save_pretrained(OUTPUT_DIR)
    print(f"  [OK]  Tokenizer saved to {OUTPUT_DIR}/")

    # c) Label mapping
    label_mapping = {
        "id2label": {str(i): c for i, c in enumerate(encoder.classes_)},
        "label2id": {c: i for i, c in enumerate(encoder.classes_)},
        "num_classes": n_classes,
    }
    with open(os.path.join(OUTPUT_DIR, "label_mapping.json"), "w") as f:
        json.dump(label_mapping, f, indent=2)
    print("  [OK]  label_mapping.json saved")

    # d) Full symptom list (unique symptoms from the dataset)
    all_symptoms = sorted(
        {
            str(df[c].iloc[i]).strip()
            for c in symptom_columns
            for i in range(len(df))
            if str(df[c].iloc[i]).strip() not in ("", "nan", "0", "0.0")
        }
    )
    with open(os.path.join(OUTPUT_DIR, "symptom_list.json"), "w") as f:
        json.dump(all_symptoms, f, indent=2)
    print(f"  [OK]  symptom_list.json saved ({len(all_symptoms)} symptoms)")

    # e) Training metadata
    meta = {
        "base_model": BASE_MODEL,
        "num_classes": n_classes,
        "max_len": MAX_LEN,
        "epochs": EPOCHS,
        "batch_size": BATCH_SIZE,
        "learning_rate": LEARNING_RATE,
        "test_accuracy": float(results["eval_accuracy"]),
        "test_f1_macro": float(results["eval_f1_macro"]),
        "dataset_rows": len(df),
        "train_samples": len(X_train),
        "test_samples": len(X_test),
        "diseases": list(encoder.classes_),
    }
    with open(os.path.join(OUTPUT_DIR, "training_report.json"), "w") as f:
        json.dump(meta, f, indent=2)
    print("  [OK]  training_report.json saved")

    elapsed = time.time() - start
    print(f"\n{'=' * 64}")
    print(f"  [OK]  Training complete in {elapsed / 60:.1f} minutes")
    print(f"  [DIR]  All artifacts saved to: {os.path.abspath(OUTPUT_DIR)}")
    print(f"  [RUN]  Run 'python run.py' to start the API server")
    print(f"{'=' * 64}")


if __name__ == "__main__":
    main()
