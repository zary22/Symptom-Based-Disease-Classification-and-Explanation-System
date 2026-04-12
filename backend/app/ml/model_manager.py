"""
Model Manager — Singleton that loads the fine-tuned Bio_ClinicalBERT
model and tokenizer exactly ONCE at application startup.

The model is kept in eval mode with gradient computation disabled
for maximum inference performance.
"""

from __future__ import annotations

import json
import os
from typing import Any, Dict, List, Optional, Tuple

import torch
import torch.nn.functional as F
from transformers import AutoModelForSequenceClassification, AutoTokenizer

from app.core.config import get_settings
from app.core.logging_config import get_logger

logger = get_logger("ml.model_manager")


class ModelManager:
    """
    Singleton-style manager for the BioBERT disease prediction model.

    Attributes
    ----------
    model       : The loaded PyTorch model (eval mode, no grad).
    tokenizer   : The BioBERT tokenizer.
    id2label    : Mapping from label index → disease name.
    label2id    : Mapping from disease name → label index.
    symptom_list: List of all known symptoms.
    device      : 'cuda' or 'cpu'.
    is_loaded   : Whether the model has been loaded successfully.
    """

    def __init__(self) -> None:
        self.model: Optional[AutoModelForSequenceClassification] = None
        self.tokenizer: Optional[AutoTokenizer] = None
        self.id2label: Dict[int, str] = {}
        self.label2id: Dict[str, int] = {}
        self.symptom_list: List[str] = []
        self.device: str = "cuda" if torch.cuda.is_available() else "cpu"
        self.is_loaded: bool = False
        self.max_len: int = 256
        self.num_classes: int = 0
        self.model_name: str = ""

    def load(self) -> None:
        """
        Load model, tokenizer, and metadata from disk.
        Should be called once during application startup.
        """
        settings = get_settings()
        model_path = settings.MODEL_PATH

        # Resolve path relative to backend_v2 directory
        if not os.path.isabs(model_path):
            model_path = os.path.join(
                os.path.dirname(os.path.dirname(os.path.dirname(__file__))),
                model_path,
            )

        logger.info(f"Loading model from: {os.path.abspath(model_path)}")

        # ── Validate model directory ───────────────────────────────────
        if not os.path.exists(model_path):
            raise FileNotFoundError(
                f"Model directory not found: {model_path}\n"
                f"Run 'python scripts/train_biobert.py' first to fine-tune the model."
            )

        # ── Load label mapping ─────────────────────────────────────────
        label_path = os.path.join(model_path, "label_mapping.json")
        if os.path.exists(label_path):
            with open(label_path, "r") as f:
                mapping = json.load(f)
            self.id2label = {int(k): v for k, v in mapping["id2label"].items()}
            self.label2id = mapping["label2id"]
            self.num_classes = mapping.get("num_classes", len(self.id2label))
            logger.info(f"  Label mapping loaded: {self.num_classes} diseases")
        else:
            logger.warning("  label_mapping.json not found — using model config")

        # ── Load symptom list ──────────────────────────────────────────
        symptom_path = os.path.join(model_path, "symptom_list.json")
        if os.path.exists(symptom_path):
            with open(symptom_path, "r") as f:
                self.symptom_list = json.load(f)
            logger.info(f"  Symptom list loaded: {len(self.symptom_list)} symptoms")
        else:
            logger.warning("  symptom_list.json not found")

        # ── Load training report for metadata ──────────────────────────
        report_path = os.path.join(model_path, "training_report.json")
        if os.path.exists(report_path):
            with open(report_path, "r") as f:
                report = json.load(f)
            self.max_len = report.get("max_len", 256)
            self.model_name = report.get("base_model", "Bio_ClinicalBERT")
            logger.info(f"  Training accuracy: {report.get('test_accuracy', 'N/A')}")

        # ── Load tokenizer ─────────────────────────────────────────────
        logger.info("  Loading tokenizer …")
        self.tokenizer = AutoTokenizer.from_pretrained(model_path)

        # ── Load model ─────────────────────────────────────────────────
        logger.info(f"  Loading model to {self.device} …")
        try:
            self.model = AutoModelForSequenceClassification.from_pretrained(
                model_path, attn_implementation="eager"
            )
        except Exception:
            self.model = AutoModelForSequenceClassification.from_pretrained(model_path)
            if hasattr(self.model.config, "_attn_implementation"):
                self.model.config._attn_implementation = "eager"

        self.model.to(self.device)
        self.model.eval()

        # Populate id2label from model config if not loaded from JSON
        if not self.id2label and hasattr(self.model.config, "id2label"):
            self.id2label = {
                int(k): v for k, v in self.model.config.id2label.items()
            }
            self.label2id = self.model.config.label2id
            self.num_classes = len(self.id2label)

        self.is_loaded = True
        logger.info(
            f"  [OK]  Model loaded successfully "
            f"({self.num_classes} classes, device={self.device})"
        )

    @torch.no_grad()
    def predict(
        self, text: str, top_k: int = 3
    ) -> List[Dict[str, Any]]:
        """
        Run inference on a symptom text and return top-K predictions.

        Parameters
        ----------
        text  : Preprocessed symptom text.
        top_k : Number of top predictions to return.

        Returns
        -------
        List of dicts: [{"disease": str, "confidence": float}, ...]
        """
        if not self.is_loaded:
            raise RuntimeError("Model not loaded. Call load() first.")

        # Tokenize
        inputs = self.tokenizer(
            text,
            max_length=self.max_len,
            padding="max_length",
            truncation=True,
            return_tensors="pt",
        ).to(self.device)

        # Forward pass
        outputs = self.model(**inputs)
        logits = outputs.logits

        # Softmax → probabilities
        probs = F.softmax(logits, dim=-1).squeeze(0)

        # Top-K
        top_k = min(top_k, len(probs))
        top_probs, top_indices = torch.topk(probs, top_k)

        results = []
        for prob, idx in zip(top_probs, top_indices):
            disease = self.id2label.get(idx.item(), f"unknown_{idx.item()}")
            results.append(
                {"disease": disease, "confidence": round(prob.item(), 4)}
            )

        return results

    def get_attention_weights(
        self, text: str
    ) -> Tuple[torch.Tensor, List[str]]:
        """
        Run a forward pass with attention output and return
        the attention weights + token list.

        Returns
        -------
        attention : Tensor of shape (num_layers, num_heads, seq_len, seq_len)
        tokens    : List of token strings
        """
        if not self.is_loaded:
            raise RuntimeError("Model not loaded. Call load() first.")

        inputs = self.tokenizer(
            text,
            max_length=self.max_len,
            padding="max_length",
            truncation=True,
            return_tensors="pt",
        ).to(self.device)

        with torch.no_grad():
            outputs = self.model(**inputs, output_attentions=True)

        if not outputs.attentions:
            raise RuntimeError(
                "Model did not return attention tensors. "
                "Check that eager attention is enabled in the model config."
            )

        # Stack all layers: (num_layers, batch, num_heads, seq_len, seq_len)
        attentions = torch.stack(outputs.attentions).squeeze(1)

        # Decode tokens (excluding padding)
        input_ids = inputs["input_ids"].squeeze(0)
        attention_mask = inputs["attention_mask"].squeeze(0)
        active_len = attention_mask.sum().item()
        tokens = self.tokenizer.convert_ids_to_tokens(input_ids[:active_len])

        return attentions[:, :, :active_len, :active_len], tokens

    def get_embeddings_layer(self):
        """Return the embedding layer for use with Captum."""
        return self.model.bert.embeddings if hasattr(self.model, "bert") else self.model.base_model.embeddings


# ── Singleton instance ─────────────────────────────────────────────────
model_manager = ModelManager()
