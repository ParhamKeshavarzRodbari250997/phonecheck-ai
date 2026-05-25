import io

import numpy as np
from PIL import Image

from .constants import IMG_SIZE
from .loader import get_view_gate_model

VIEW_CATEGORIES = ["back", "front", "other"]
VIEW_THRESHOLD = 0.6

GUIDE_TO_EXPECTED = {
    "flat_front": "front",
    "tilt45_front": "front",
    "flat_back": "back",
    "tilt45_back": "back",
    "edge_left": "other",
    "edge_right": "other",
    "edge_top": "other",
    "edge_bottom": "other",
}


def predict_view(image: Image.Image) -> tuple[str, float, dict[str, float]]:
    model = get_view_gate_model()
    if model is None:
        return "front", 1.0, {c: (1.0 if c == "front" else 0.0) for c in VIEW_CATEGORIES}

    img = image.convert("RGB").resize(IMG_SIZE)
    preds = model.predict(np.expand_dims(np.array(img) / 255.0, 0), verbose=0)[0]
    idx = int(np.argmax(preds))
    conf = float(preds[idx])
    probs = {VIEW_CATEGORIES[i]: float(preds[i]) for i in range(len(VIEW_CATEGORIES))}
    return VIEW_CATEGORIES[idx], conf, probs


def validate_view(image: Image.Image, guide: str) -> dict:
    expected = GUIDE_TO_EXPECTED.get(guide)
    if expected is None:
        return {
            "ok": True,
            "status": "ok",
            "expected": None,
            "predicted": None,
            "confidence": 1.0,
            "message": "No positioning check for this step.",
        }

    predicted, confidence, probabilities = predict_view(image)

    if predicted == "other" and expected != "other" and confidence > VIEW_THRESHOLD:
        return {
            "ok": False,
            "status": "no_phone",
            "expected": expected,
            "predicted": predicted,
            "confidence": confidence,
            "probabilities": probabilities,
            "message": "No phone detected. Center the phone in the frame.",
        }

    if predicted == "other" and expected == "other" and confidence > VIEW_THRESHOLD:
        return {
            "ok": True,
            "status": "ok",
            "expected": expected,
            "predicted": predicted,
            "confidence": confidence,
            "probabilities": probabilities,
            "message": "Edge position looks good. Hold steady.",
        }

    if predicted != expected and confidence > VIEW_THRESHOLD:
        label = {"front": "front", "back": "back", "other": "edge"}.get(predicted, predicted)
        need = {"front": "front", "back": "back", "other": "edge"}.get(expected, expected)
        return {
            "ok": False,
            "status": "wrong",
            "expected": expected,
            "predicted": predicted,
            "confidence": confidence,
            "probabilities": probabilities,
            "message": f"Wrong angle — showing {label}, need {need}.",
        }

    if confidence <= VIEW_THRESHOLD:
        return {
            "ok": False,
            "status": "uncertain",
            "expected": expected,
            "predicted": predicted,
            "confidence": confidence,
            "probabilities": probabilities,
            "message": "Hold the phone steady and align with the guide.",
        }

    return {
        "ok": True,
        "status": "ok",
        "expected": expected,
        "predicted": predicted,
        "confidence": confidence,
        "probabilities": probabilities,
        "message": "Position looks good. Hold steady.",
    }


def validate_view_bytes(image_bytes: bytes, guide: str) -> dict:
    image = Image.open(io.BytesIO(image_bytes))
    return validate_view(image, guide)
