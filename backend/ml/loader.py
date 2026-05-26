import os

os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "2")
os.environ.setdefault("CUDA_VISIBLE_DEVICES", "-1")

from .constants import ML_ROOT
from .preprocessing import load_yolo_model, yolo_weights_available

_tf = None
_front_model = None
_back_model = None
_edge_model = None
_yolo_model = None
_yolo_tried = False
_view_gate_model = None


def _get_tf():
    """Import TensorFlow only when needed (after YOLO can initialize on CPU)."""
    global _tf
    if _tf is None:
        import tensorflow as tf

        try:
            tf.config.set_visible_devices([], "GPU")
        except Exception:
            pass
        _tf = tf
    return _tf


def _load_keras(path):
    return _get_tf().keras.models.load_model(path)


def get_phone_model(side: str):
    global _front_model, _back_model
    if side == "front":
        if _front_model is None:
            path = ML_ROOT / "phone_classifier_front.keras"
            if path.exists():
                _front_model = _load_keras(path)
        return _front_model
    if _back_model is None:
        path = ML_ROOT / "phone_classifier_back.keras"
        if path.exists():
            _back_model = _load_keras(path)
    return _back_model


def get_edge_model():
    global _edge_model
    if _edge_model is None:
        path = ML_ROOT / "edge_classifier_merged.keras"
        if path.exists():
            _edge_model = _load_keras(path)
    return _edge_model


def get_yolo_model():
    global _yolo_model, _yolo_tried
    if not _yolo_tried:
        _yolo_tried = True
        _yolo_model = load_yolo_model()
    return _yolo_model


def get_view_gate_model():
    global _view_gate_model
    if _view_gate_model is None:
        path = ML_ROOT / "view_gate_v2.keras"
        if path.exists():
            _view_gate_model = _load_keras(path)
    return _view_gate_model


def models_ready() -> dict:
    # YOLO (PyTorch) must load before TensorFlow .keras weights on CPU-only hosts;
    # otherwise cuInit can segfault when both runtimes are in the same process.
    yolo = get_yolo_model()
    return {
        "front": get_phone_model("front") is not None,
        "back": get_phone_model("back") is not None,
        "edge": get_edge_model() is not None,
        "yolo": yolo is not None,
        "yolo_weights": yolo_weights_available(),
        "view_gate": get_view_gate_model() is not None,
    }
