import numpy as np
from PIL import Image

from .constants import (
    CATEGORIES,
    CLAHE_BACK,
    CLAHE_FRONT,
    EDGE_CATEGORIES,
    GOOD_THRESHOLD,
    GRADE_ORDER,
    IMG_SIZE,
    MINT_THRESHOLD,
)
from .loader import get_edge_model, get_phone_model, get_yolo_model
from .preprocessing import apply_clahe_pil, apply_sharpen_pil, split_into_tiles_pil, yolo_crop_pil


def predict_phone(model, image: Image.Image, clahe_on: bool = False, sharpen_on: bool = False):
    img = image.convert("RGB")
    if sharpen_on:
        img = apply_sharpen_pil(img)
    img = img.resize(IMG_SIZE)
    if clahe_on:
        img = apply_clahe_pil(img)
    preds = model.predict(np.expand_dims(np.array(img) / 255.0, 0), verbose=0)[0]
    idx = int(np.argmax(preds))
    conf = float(preds[idx])
    if CATEGORIES[idx] == "mint" and conf < GOOD_THRESHOLD:
        masked = preds.copy()
        masked[idx] = -1
        idx = int(np.argmax(masked))
        conf = float(preds[idx])
    probs = {CATEGORIES[i]: float(preds[i]) for i in range(3)}
    return CATEGORIES[idx], conf, probs


def predict_edge(model, image: Image.Image, clahe_on: bool = False, yolo_model=None):
    cropped = yolo_crop_pil(image, yolo_model)
    tiles = split_into_tiles_pil(cropped, num_tiles=3, overlap=0.15)
    tile_results = []
    for tile in tiles:
        img = tile.convert("RGB").resize(IMG_SIZE)
        if clahe_on:
            img = apply_clahe_pil(img)
        preds = model.predict(np.expand_dims(np.array(img) / 255.0, 0), verbose=0)[0]
        idx = int(np.argmax(preds))
        conf = float(preds[idx])
        if EDGE_CATEGORIES[idx] == "mint" and conf < MINT_THRESHOLD:
            idx = 1
            conf = float(preds[1])
        tile_results.append(
            (EDGE_CATEGORIES[idx], conf, {EDGE_CATEGORIES[i]: float(preds[i]) for i in range(2)})
        )
    worst = tile_results[0]
    for r in tile_results[1:]:
        if GRADE_ORDER.get(r[0], 2) < GRADE_ORDER.get(worst[0], 2):
            worst = r
    return worst


def worst_case(results):
    if not results:
        return None
    w = results[0]
    for r in results[1:]:
        if GRADE_ORDER.get(r[0], 2) < GRADE_ORDER.get(w[0], 2):
            w = r
    return w


def grade_to_dict(cls: str, conf: float, probs: dict) -> dict:
    return {"grade": cls, "confidence": conf, "probabilities": probs}


def run_scan_analysis(photos: dict, brand: str, model_name: str) -> dict:
    """photos: step_key -> PIL Image"""
    yolo = get_yolo_model()
    front_model = get_phone_model("front")
    back_model = get_phone_model("back")
    edge_model = get_edge_model()

    front_keys = [k for k in ("cf1", "cf2") if k in photos]
    back_keys = [k for k in ("cb1", "cb2") if k in photos]
    edge_keys = {"cel": "Left", "cer": "Right", "cet": "Top", "ceb": "Bottom"}

    front_results = []
    if front_model:
        for k in front_keys:
            front_results.append(predict_phone(front_model, photos[k], clahe_on=CLAHE_FRONT, sharpen_on=True))
    front_v = worst_case(front_results) or ("mint", 0.5, {})

    back_results = []
    if back_model:
        for k in back_keys:
            back_results.append(predict_phone(back_model, photos[k], clahe_on=CLAHE_BACK))
    back_v = worst_case(back_results) or ("mint", 0.5, {})

    edge_result_list = []
    has_edges = all(k in photos for k in edge_keys)
    if has_edges:
        for key, name in edge_keys.items():
            if edge_model:
                cls, conf, probs = predict_edge(edge_model, photos[key], clahe_on=False, yolo_model=yolo)
            else:
                cls, conf, probs = "mint", 0.5, {"mint": 0.5, "used": 0.5}
            edge_result_list.append((name, cls, conf, probs))

    from .repair import get_edge_repair_estimate, get_repair_estimate
    from .verdict import build_overall_verdict

    overall = build_overall_verdict(front_v, back_v, edge_result_list, brand, model_name)

    return {
        "front": grade_to_dict(*front_v),
        "back": grade_to_dict(*back_v),
        "edges": [
            {"name": n, **grade_to_dict(c, conf, probs)}
            for n, c, conf, probs in edge_result_list
        ],
        "overall": overall,
        "models_loaded": {
            "front": front_model is not None,
            "back": back_model is not None,
            "edge": edge_model is not None,
        },
    }
