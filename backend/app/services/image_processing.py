
import io
from typing import Tuple

from PIL import Image, ImageOps, UnidentifiedImageError


def load_image_from_bytes(
    data: bytes,
    max_side: int = 1280,
) -> Image.Image:
    try:
        img = Image.open(io.BytesIO(data))
        img = ImageOps.exif_transpose(img).convert("RGB")

    except (UnidentifiedImageError, OSError) as e:
        raise ValueError(
            "File bukan gambar yang valid."
        ) from e

    if max(img.size) > max_side:
        img.thumbnail(
            (max_side, max_side),
            Image.Resampling.LANCZOS,
        )

    return img


def crop_with_padding(
    image: Image.Image,
    bbox: Tuple[float, float, float, float],
    pad: float = 0.10,
) -> Image.Image:
    """Memotong area bounding box dengan padding."""

    width, height = image.size

    if len(bbox) != 4:
        raise ValueError("Bounding box harus memiliki empat koordinat.")

    x1, y1, x2, y2 = [float(v) for v in bbox]

    if x2 <= x1 or y2 <= y1:
        raise ValueError("Bounding box tidak valid.")

    box_width = x2 - x1
    box_height = y2 - y1

    pad_x = box_width * max(0.0, pad)
    pad_y = box_height * max(0.0, pad)

    left = max(0, int(x1 - pad_x))
    top = max(0, int(y1 - pad_y))
    right = min(width, int(x2 + pad_x))
    bottom = min(height, int(y2 + pad_y))

    if right - left < 4 or bottom - top < 4:
        raise ValueError("Area crop terlalu kecil.")

    return image.crop((left, top, right, bottom))


def normalize_bbox(
    bbox: Tuple[float, float, float, float],
    w: int,
    h: int,
) -> dict:
    """Mengubah koordinat pixel menjadi koordinat 0..1."""

    if w <= 0 or h <= 0:
        raise ValueError("Ukuran gambar tidak valid.")

    x1, y1, x2, y2 = [float(v) for v in bbox]

    clamp = lambda value: max(0.0, min(1.0, value))

    return {
        "x1": round(clamp(x1 / w), 5),
        "y1": round(clamp(y1 / h), 5),
        "x2": round(clamp(x2 / w), 5),
        "y2": round(clamp(y2 / h), 5),
    }
