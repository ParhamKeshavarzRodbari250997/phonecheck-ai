import os
from pathlib import Path

# Model weights live in the project root (phone check ai/).
_default_ml_root = Path(__file__).resolve().parents[2]
_ml_dir = os.environ.get("ML_MODEL_DIR", "").strip()
ML_ROOT = Path(_ml_dir) if _ml_dir else _default_ml_root

IMG_SIZE = (224, 224)
OLLAMA_BASE_URL = os.getenv("OLLAMA_HOST", "http://127.0.0.1:11434")
VISION_MODEL = os.getenv("OLLAMA_VISION_MODEL", "qwen3-vl:8b")

CATEGORIES = ["damaged", "mint", "used"]
EDGE_CATEGORIES = ["mint", "used"]

CLASS_CONFIG = {
    "mint": {
        "label": "MINT",
        "tag": "Sell As-Is",
        "desc": "No damage found. Sell at full price.",
        "color": "#34D399",
        "resale_pct": 1.0,
    },
    "used": {
        "label": "USED",
        "tag": "Discount 15-20%",
        "desc": "Cosmetic wear but works fine.",
        "color": "#FBBF24",
        "resale_pct": 0.82,
    },
    "damaged": {
        "label": "DAMAGED",
        "tag": "Repair First",
        "desc": "Cracks or damage detected.",
        "color": "#F87171",
        "resale_pct": 0.55,
    },
}

GRADE_ORDER = {"damaged": 0, "used": 1, "mint": 2}

CLAHE_FRONT = False
CLAHE_BACK = True
CLAHE_SIDE = False

GOOD_THRESHOLD = 0.6
MINT_THRESHOLD = 0.6
