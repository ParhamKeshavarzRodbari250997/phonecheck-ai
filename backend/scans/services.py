from PIL import Image

from ml.loader import models_ready
from ml.predictors import run_scan_analysis
from ml.steps import SCAN_MODES, steps_for_mode

from .models import Scan


def scan_summary(scan: Scan) -> dict:
    grade = None
    if scan.result_json and isinstance(scan.result_json, dict):
        overall = scan.result_json.get("overall") or {}
        grade = overall.get("grade")
    return {
        "id": str(scan.id),
        "brand": scan.brand,
        "phone_model": scan.phone_model,
        "mode": scan.mode,
        "status": scan.status,
        "overall_grade": grade,
        "photo_count": scan.photos.count(),
        "created_at": scan.created_at.isoformat(),
        "updated_at": scan.updated_at.isoformat(),
    }


def scan_to_dict(scan: Scan, include_steps: bool = False) -> dict:
    data = {
        "id": str(scan.id),
        "brand": scan.brand,
        "phone_model": scan.phone_model,
        "mode": scan.mode,
        "status": scan.status,
        "result": scan.result_json,
        "error_message": scan.error_message or None,
        "photos": [
            {
                "step_key": p.step_key,
                "url": p.image.url if p.image else None,
                "uploaded_at": p.uploaded_at.isoformat(),
            }
            for p in scan.photos.all()
        ],
        "created_at": scan.created_at.isoformat(),
        "updated_at": scan.updated_at.isoformat(),
    }
    if include_steps:
        data["steps"] = steps_for_mode(scan.mode)
        data["mode_info"] = {
            "name": SCAN_MODES[scan.mode]["name"],
            "photos": SCAN_MODES[scan.mode]["photos"],
        }
    return data


def load_photos_pil(scan: Scan) -> dict:
    photos = {}
    for photo in scan.photos.all():
        photos[photo.step_key] = Image.open(photo.image.path).convert("RGB")
    return photos


def analyze_scan(scan: Scan) -> dict:
    required_keys = [s["key"] for s in steps_for_mode(scan.mode)]
    uploaded = {p.step_key for p in scan.photos.all()}
    missing = [k for k in required_keys if k not in uploaded]
    if missing:
        raise ValueError(f"Missing photos: {', '.join(missing)}")

    ready = models_ready()
    if not ready["front"] or not ready["back"]:
        raise RuntimeError(
            "CNN models not found. Place phone_classifier_front.keras and "
            "phone_classifier_back.keras in the project root."
        )

    scan.status = Scan.Status.ANALYZING
    scan.save(update_fields=["status", "updated_at"])

    try:
        photos = load_photos_pil(scan)
        result = run_scan_analysis(photos, scan.brand, scan.phone_model)
        scan.result_json = result
        scan.status = Scan.Status.COMPLETE
        scan.error_message = ""
        scan.save(update_fields=["result_json", "status", "error_message", "updated_at"])
        return result
    except Exception as exc:
        scan.status = Scan.Status.FAILED
        scan.error_message = str(exc)
        scan.save(update_fields=["status", "error_message", "updated_at"])
        raise
