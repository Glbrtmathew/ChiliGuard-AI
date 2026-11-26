
"""Model 1: deteksi fase pertumbuhan tanaman cabai menggunakan RF-DETR."""

from __future__ import annotations

import logging
from typing import Dict, List, Optional

from PIL import Image

from app.config import Settings
from app.models.base_loader import (
    extract_class_names,
    extract_display_names,
    get_any,
    get_checkpoint_path,
    load_info,
    resolve_device,
)

logger = logging.getLogger(__name__)

RFDETR_VARIANTS = {
    "nano": "RFDETRNano",
    "small": "RFDETRSmall",
    "medium": "RFDETRMedium",
    "large": "RFDETRLarge",
    "base": "RFDETRBase",
}


def detect_variant(info: Dict) -> str:
    """Menentukan varian RF-DETR berdasarkan metadata."""

    explicit = get_any(
        info,
        ["model_size", "variant", "size", "rfdetr_size"],
    )

    pool = [str(explicit).lower()] if explicit else []

    pool += [
        str(get_any(info, [key], "")).lower()
        for key in (
            "model_name",
            "architecture",
            "model_type",
            "model_class",
            "model",
            "name",
        )
    ]

    for value in pool:
        for variant in RFDETR_VARIANTS:
            if variant in value:
                return variant

    raise ValueError(
        "Varian RF-DETR tidak ditemukan dalam metadata. "
        "Pastikan model_name atau model_size berisi nama varian."
    )


class Model1Loader:

    def __init__(self, settings: Settings):
        self.settings = settings

        self.model = None
        self.info: Dict = {}

        self.task = "detection"
        self.variant = "nano"

        self.class_names: List[str] = []
        self.display_names: Dict[str, str] = {}

        self.class_id_offset: Optional[int] = None

        self.device = resolve_device(settings.DEVICE)
        self.format = "rfdetr"

        self.checkpoint_path = None

    @property
    def loaded(self) -> bool:
        return self.model is not None

    def load(self) -> None:
        """Memuat metadata dan checkpoint RF-DETR."""

        try:
            import rfdetr
        except ImportError as e:
            raise ImportError(
                "Paket 'rfdetr' belum terpasang. "
                "Jalankan: pip install rfdetr"
            ) from e

        model_dir = self.settings.resolve_dir(
            self.settings.MODEL1_DIR
        )

        self.info = load_info(
            model_dir,
            "model_info1.json",
        )

        self.class_names = extract_class_names(self.info)
        self.display_names = extract_display_names(self.info)

        if not self.class_names:
            raise ValueError(
                "Daftar kelas Model 1 tidak ditemukan "
                "di info_model1.json."
            )

        offset = get_any(
            self.info,
            ["class_id_offset"],
        )

        if offset is not None:
            self.class_id_offset = int(offset)

        self.variant = detect_variant(self.info)
        cls_name = RFDETR_VARIANTS[self.variant]

        if not hasattr(rfdetr, cls_name):
            raise ImportError(
                f"Versi rfdetr tidak memiliki {cls_name}. "
                "Periksa versi paket RF-DETR."
            )

        self.checkpoint_path = get_checkpoint_path(
            model_dir,
            self.info,
        )

        kwargs = {
            "pretrain_weights": str(self.checkpoint_path),
            "num_classes": len(self.class_names),
        }

        resolution = get_any(
            self.info,
            ["resolution", "input_size", "img_size", "image_size"],
        )

        if isinstance(resolution, (list, tuple)):
            resolution = resolution[0]

        if resolution is not None:
            kwargs["resolution"] = int(resolution)

        model_class = getattr(rfdetr, cls_name)

        self.model = model_class(**kwargs)

        if self.settings.RFDETR_OPTIMIZE:
            try:
                self.model.optimize_for_inference()
            except Exception as e:
                logger.warning(
                    "Optimasi RF-DETR dilewati: %s",
                    e,
                )

        logger.info(
            "Model 1 berhasil dimuat | varian=RF-DETR-%s "
            "| kelas=%s | checkpoint=%s",
            self.variant,
            self.class_names,
            self.checkpoint_path,
        )

    def display(self, label: str) -> str:
        return self.display_names.get(
            label,
            label.replace("_", " ").title(),
        )

    def _resolve_names(
        self,
        class_ids: List[int],
        data_names=None,
    ) -> List[str]:

        if data_names is not None:
            try:
                names = list(data_names)

                if len(names) == len(class_ids):
                    return [str(name) for name in names]

            except (TypeError, ValueError):
                pass

        offset = self.class_id_offset or 0
        resolved_names = []

        for class_id in class_ids:
            class_index = class_id - offset

            if 0 <= class_index < len(self.class_names):
                label = self.class_names[class_index]
            else:
                label = f"class_{class_id}"

                logger.warning(
                    "Class ID %s tidak cocok dengan daftar kelas. "
                    "Periksa class_id_offset.",
                    class_id,
                )

            resolved_names.append(label)

        return resolved_names

    def predict(self, image: Image.Image) -> Dict:
        """Mendeteksi fase pertumbuhan tanaman."""

        if not self.loaded:
            raise RuntimeError("Model 1 belum dimuat.")

        if not isinstance(image, Image.Image):
            raise TypeError("Input harus berupa PIL Image.")

        result = {
            "task": "detection",
            "detections": [],
            "classification": None,
        }

        detections = self.model.predict(
            image.convert("RGB"),
            threshold=self.settings.DETECTION_CONF_THRESHOLD,
        )

        if isinstance(detections, list):
            if not detections:
                return result

            detections = detections[0]

        if detections is None:
            return result

        xyxy = getattr(detections, "xyxy", None)

        if xyxy is None:
            return result

        xyxy = xyxy.tolist()

        if len(xyxy) == 0:
            return result

        confidence = getattr(detections, "confidence", None)

        if confidence is not None:
            confidence = confidence.tolist()
        else:
            confidence = [1.0] * len(xyxy)

        class_ids = getattr(detections, "class_id", None)

        if class_ids is not None:
            class_ids = [
                int(class_id)
                for class_id in class_ids.tolist()
            ]
        else:
            class_ids = [0] * len(xyxy)

        data_names = None

        try:
            detection_data = getattr(detections, "data", None)

            if detection_data and "class_name" in detection_data:
                data_names = detection_data["class_name"]

        except (KeyError, TypeError, AttributeError):
            pass

        labels = self._resolve_names(
            class_ids,
            data_names,
        )

        items = []

        for box, score, label in zip(
            xyxy,
            confidence,
            labels,
        ):
            items.append({
                "label": label,
                "display_label": self.display(label),
                "confidence": round(float(score), 4),
                "bbox": [float(value) for value in box],
            })

        items.sort(
            key=lambda item: item["confidence"],
            reverse=True,
        )

        result["detections"] = items[
            :self.settings.MAX_DETECTIONS
        ]

        return result

    def describe(self) -> Dict:
        return {
            "loaded": self.loaded,
            "name": self.info.get(
                "model_name",
                "RF-DETR Nano",
            ),
            "task": "detection",
            "architecture": f"RF-DETR ({self.variant})",
            "format": self.format,
            "classes": self.class_names,
            "class_id_offset": self.class_id_offset,
            "device": str(self.device),
        }
