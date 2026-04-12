"""
Explainability (XAI) service — three BERT-compatible methods.

1. Attention Weight Extraction   (fast, always available)
2. Integrated Gradients / Captum (fast, gradient-based)
3. SHAP for Transformers         (slow, opt-in)

Each method returns a dict mapping symptom tokens to importance scores.
"""

from __future__ import annotations

import re
from typing import Any, Dict, List

import torch
import torch.nn.functional as F

from app.core.logging_config import get_logger
from app.ml.model_manager import model_manager

logger = get_logger("services.explainability")

# Tokens to ignore in explanations (BERT special tokens + filler words)
IGNORE_TOKENS = {
    "[CLS]", "[SEP]", "[PAD]", "[UNK]",
    "patient", "presents", "with", "reports",
    "additionally", "the", "a", "an", "and",
    "or", "is", "are", "has", "have", "had",
    "i", "my", "me", ".",  ",", ":", "-",
}


def _aggregate_subword_scores(
    tokens: List[str], scores: List[float]
) -> Dict[str, float]:
    """
    Merge WordPiece sub-tokens (e.g., 'head', '##ache' → 'headache')
    and filter out noise tokens.

    Returns a dict of {word: score} sorted by absolute score descending.
    """
    merged: Dict[str, float] = {}
    current_word = ""
    current_scores: List[float] = []

    for token, score in zip(tokens, scores):
        if token in IGNORE_TOKENS:
            continue

        if token.startswith("##"):
            # Continuation of current word
            current_word += token[2:]
            current_scores.append(score)
        else:
            # Save previous word
            if current_word and current_word.lower() not in IGNORE_TOKENS:
                merged[current_word] = round(
                    sum(current_scores) / len(current_scores), 4
                )
            current_word = token
            current_scores = [score]

    # Don't forget the last word
    if current_word and current_word.lower() not in IGNORE_TOKENS:
        merged[current_word] = round(
            sum(current_scores) / len(current_scores), 4
        )

    # Sort by absolute value descending
    sorted_merged = dict(
        sorted(merged.items(), key=lambda x: abs(x[1]), reverse=True)
    )
    return sorted_merged


# ── Method 1: Attention Weights ────────────────────────────────────────


def explain_attention(text: str) -> Dict[str, float]:
    """
    Extract attention weights from the last BERT layer,
    averaged across all attention heads.

    Fast (~0ms extra) and always available.
    """
    try:
        attentions, tokens = model_manager.get_attention_weights(text)

        # Use last layer, average across heads
        # Shape: (num_heads, seq_len, seq_len) → (seq_len, seq_len)
        last_layer = attentions[-1].mean(dim=0)

        # CLS token attention to all other tokens (row 0)
        cls_attention = last_layer[0].cpu().tolist()

        return _aggregate_subword_scores(tokens, cls_attention)

    except Exception as e:
        logger.error(f"Attention extraction failed: {e}")
        return {}


# ── Method 2: Integrated Gradients (Captum) ───────────────────────────


def explain_integrated_gradients(
    text: str, predicted_class: int
) -> Dict[str, float]:
    """
    Compute token-level Integrated Gradients attributions using Captum.

    Moderately fast (~0.5s) and provides gradient-based feature importance.
    """
    try:
        from captum.attr import LayerIntegratedGradients

        mm = model_manager

        # Tokenize
        inputs = mm.tokenizer(
            text,
            max_length=mm.max_len,
            padding="max_length",
            truncation=True,
            return_tensors="pt",
        ).to(mm.device)

        input_ids = inputs["input_ids"]
        attention_mask = inputs["attention_mask"]

        # Create a forward function for Captum
        def forward_func(input_ids, attention_mask):
            outputs = mm.model(
                input_ids=input_ids,
                attention_mask=attention_mask,
            )
            return outputs.logits

        embeddings_layer = mm.get_embeddings_layer()

        lig = LayerIntegratedGradients(
            forward_func,
            embeddings_layer.word_embeddings,
        )

        attributions = lig.attribute(
            inputs=input_ids,
            baselines=torch.zeros_like(input_ids),
            additional_forward_args=(attention_mask,),
            target=predicted_class,
            n_steps=20,
            internal_batch_size=1,
        )

        # Aggregate attributions: sum over embedding dim → per-token score
        attr_scores = attributions.sum(dim=-1).squeeze(0)
        attr_scores = attr_scores / torch.norm(attr_scores)
        attr_scores = attr_scores.cpu().tolist()

        # Get tokens (excluding padding)
        active_len = attention_mask.sum().item()
        tokens = mm.tokenizer.convert_ids_to_tokens(
            input_ids.squeeze(0)[:active_len]
        )
        scores = attr_scores[:active_len]

        return _aggregate_subword_scores(tokens, scores)

    except ImportError:
        logger.warning("Captum not installed — skipping Integrated Gradients")
        return {}
    except Exception as e:
        logger.error(f"Integrated Gradients failed: {e}")
        return {}


# ── Method 3: SHAP for Transformers ───────────────────────────────────


def explain_shap(text: str) -> Dict[str, float]:
    """
    Compute SHAP values using the transformers pipeline integration.

    Slow (~3-5s) but provides the gold-standard SHAP values.
    Only runs when explicitly enabled.
    """
    try:
        import shap
        from transformers import pipeline

        mm = model_manager

        # Create a text classification pipeline
        pipe = pipeline(
            "text-classification",
            model=mm.model,
            tokenizer=mm.tokenizer,
            top_k=None,
            device=mm.device,
        )

        # Build SHAP explainer
        explainer = shap.Explainer(pipe)

        # Compute SHAP values
        shap_values = explainer([text])

        # Extract values for the top predicted class
        values = shap_values.values[0]
        tokens = shap_values.data[0]

        if len(values.shape) > 1:
            # Multi-class: take the max class
            class_idx = values.sum(axis=0).argmax()
            scores = values[:, class_idx].tolist()
        else:
            scores = values.tolist()

        return _aggregate_subword_scores(list(tokens), scores)

    except ImportError:
        logger.warning("SHAP not installed — skipping SHAP analysis")
        return {}
    except Exception as e:
        logger.error(f"SHAP analysis failed: {e}")
        return {}


# ── Main Entry Point ──────────────────────────────────────────────────


def explain(
    text: str,
    predicted_class: int,
    enable_shap: bool = False,
    enable_ig: bool = True,
    enable_attention: bool = True,
) -> Dict[str, Dict[str, float]]:
    """
    Run enabled XAI methods and return combined results.

    Parameters
    ----------
    text             : Preprocessed symptom text.
    predicted_class  : Index of the predicted disease class.
    enable_shap      : Whether to run SHAP (slow).
    enable_ig        : Whether to run Integrated Gradients.
    enable_attention : Whether to run attention extraction.

    Returns
    -------
    Dict with keys: 'attention', 'integrated_gradients', 'shap'
    Each value is a {token: score} dict.
    """
    results: Dict[str, Dict[str, float]] = {}

    if enable_attention:
        logger.info("  Running attention analysis …")
        results["attention"] = explain_attention(text)

    if enable_ig:
        logger.info("  Running Integrated Gradients …")
        results["integrated_gradients"] = explain_integrated_gradients(
            text, predicted_class
        )

    if enable_shap:
        logger.info("  Running SHAP analysis (this may take a few seconds) …")
        results["shap"] = explain_shap(text)

    logger.info(f"  XAI complete: {list(results.keys())}")
    return results
