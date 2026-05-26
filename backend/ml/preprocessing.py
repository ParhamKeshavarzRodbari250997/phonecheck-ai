import os

import cv2
import numpy as np
from PIL import Image, ImageFilter

from .constants import IMG_SIZE


def apply_clahe_pil(pil_image: Image.Image) -> Image.Image:
    img = np.array(pil_image.convert("RGB"))
    bgr = cv2.cvtColor(img, cv2.COLOR_RGB2BGR)
    lab = cv2.cvtColor(bgr, cv2.COLOR_BGR2LAB)
    clahe = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8))
    lab[:, :, 0] = clahe.apply(lab[:, :, 0])
    enhanced = cv2.cvtColor(lab, cv2.COLOR_LAB2RGB)
    return Image.fromarray(enhanced)


def apply_sharpen_pil(pil_image: Image.Image) -> Image.Image:
    img = pil_image.convert("RGB")
    return img.filter(ImageFilter.UnsharpMask(radius=2, percent=150, threshold=3))


def yolo_crop_pil(pil_image: Image.Image, yolo_model) -> Image.Image:
    if yolo_model is None:
        return pil_image
    try:
        img_array = np.array(pil_image.convert("RGB"))
        results = yolo_model.predict(img_array, conf=0.25, verbose=False, device="cpu")
        if results and len(results[0].boxes) > 0:
            boxes = results[0].boxes
            best_idx = int(boxes.conf.argmax())
            x1, y1, x2, y2 = boxes.xyxy[best_idx].cpu().numpy().astype(int)
            h, w = img_array.shape[:2]
            pad_x = int((x2 - x1) * 0.1)
            pad_y = int((y2 - y1) * 0.1)
            x1, y1 = max(0, x1 - pad_x), max(0, y1 - pad_y)
            x2, y2 = min(w, x2 + pad_x), min(h, y2 + pad_y)
            cropped = img_array[y1:y2, x1:x2]
            if cropped.size > 0:
                return Image.fromarray(cropped)
    except Exception:
        pass
    return pil_image


def split_into_tiles_pil(pil_image: Image.Image, num_tiles: int = 3, overlap: float = 0.15):
    img_array = np.array(pil_image.convert("RGB"))
    h, w = img_array.shape[:2]
    tiles = []
    if w >= h:
        total = w
        tile_size = int(total / (num_tiles - (num_tiles - 1) * overlap))
        for i in range(num_tiles):
            start = int(i * tile_size * (1 - overlap))
            end = min(start + tile_size, total)
            if i == num_tiles - 1:
                end = total
                start = max(0, end - tile_size)
            tile = img_array[:, start:end]
            if tile.size > 0:
                tiles.append(Image.fromarray(tile))
    else:
        total = h
        tile_size = int(total / (num_tiles - (num_tiles - 1) * overlap))
        for i in range(num_tiles):
            start = int(i * tile_size * (1 - overlap))
            end = min(start + tile_size, total)
            if i == num_tiles - 1:
                end = total
                start = max(0, end - tile_size)
            tile = img_array[start:end, :]
            if tile.size > 0:
                tiles.append(Image.fromarray(tile))
    while len(tiles) < num_tiles:
        tiles.append(tiles[-1] if tiles else pil_image)
    return tiles


def yolo_weights_available() -> bool:
    from .constants import ML_ROOT

    return any((ML_ROOT / name).exists() for name in ("best_yolo_v22.pt", "best.pt"))


def load_yolo_model():
    from .constants import ML_ROOT

    os.environ["CUDA_VISIBLE_DEVICES"] = "-1"
    for name in ("best_yolo_v22.pt", "best.pt"):
        yolo_path = ML_ROOT / name
        if not yolo_path.exists():
            continue
        try:
            import torch

            if hasattr(torch, "set_default_device"):
                try:
                    torch.set_default_device("cpu")
                except Exception:
                    pass
            from ultralytics import YOLO

            model = YOLO(str(yolo_path))
            return model
        except Exception as exc:
            print(f"YOLO load failed ({name}): {exc}")
    return None
