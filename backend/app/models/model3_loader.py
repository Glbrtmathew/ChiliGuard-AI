
"""Model 3: deteksi individual daun cabai menggunakan YOLO11n."""

from __future__ import annotations

import logging
from pathlib import Path
from typing import Dict, List

from PIL import Image

from app.config import Settings

logger = logging.getLogger(__name__)


class Model3Loader:

    def __init__(self, settings: Settings):
        self.settings = settings

        self.model = None
        self.info: Dict = {}
        self.class_names: List[str] = []

        self.checkpoint_path: Path | None = None
        self.device = "cpu"

    @property
    def loaded(self) -> bool:
        return self.model is not None

    def load(self) -> None:
        try:
            import torch
            from ultralytics import YOLO

        except ImportError as exc:
            raise ImportError(
                "Ultralytics belum terpasang. Jalankan: "
                "python -m pip install ultralytics"
            ) from exc

        model_dir = self.settings.resolve_dir(
            self.settings.MODEL3_DIR
        )

        metadata_path = model_dir / "model_info3.json"

        if not metadata_path.exists():
            raise FileNotFoundError(
                f"Metadata Model 3 tidak ditemukan: {metadata_path}"
            )

        import json

        with metadata_path.open("r", encoding="utf-8") as file:
            self.info = json.load(file)

        architecture = str(
            self.info.get("architecture", "")
        ).lower()

        framework = str(
            self.info.get("framework", "")
        ).lower()

        task = str(
            self.info.get("task", "")
        ).lower()

        if "yolo" not in architecture:
            raise ValueError(
                f"Arsitektur Model 3 tidak sesuai: {architecture}"
            )

        if framework != "ultralytics":
            raise ValueError(
                f"Framework Model 3 tidak sesuai: {framework}"
            )

        if task != "object_detection":
            raise ValueError(
                f"Task Model 3 tidak sesuai: {task}"
            )

        self.class_names = self.info.get("classes", [])

        if not self.class_names:
            raise ValueError(
                "Daftar kelas Model 3 tidak ditemukan."
            )

        weights_name = self.info.get(
            "weights_file",
            "model3.pt",
        )

        self.checkpoint_path = model_dir / weights_name

        if not self.checkpoint_path.exists():
            raise FileNotFoundError(
                f"Checkpoint Model 3 tidak ditemukan: "
                f"{self.checkpoint_path}"
            )

        configured_device = str(
            self.settings.DEVICE
        ).lower()

        if configured_device == "auto":
            self.device = (
                "0" if torch.cuda.is_available() else "cpu"
            )
        elif configured_device == "cuda":
            self.device = "0"
        else:
            self.device = configured_device

        self.model = YOLO(str(self.checkpoint_path))

        model_names = self.model.names

        if isinstance(model_names, dict):
            loaded_names = [
                str(model_names[key])
                for key in sorted(model_names)
            ]
        else:
            loaded_names = [
                str(name) for name in model_names
            ]

        if len(loaded_names) != len(self.class_names):
            raise ValueError(
                "Jumlah kelas checkpoint Model 3 tidak cocok "
                "dengan model_info3.json. "
                f"Checkpoint: {loaded_names}; "
                f"Metadata: {self.class_names}"
            )

        logger.info(
            "Model 3 berhasil dimuat | architecture=%s "
            "| classes=%s | device=%s | checkpoint=%s",
            architecture,
            self.class_names,
            self.device,
            self.checkpoint_path,
        )

    def predict(self, image: Image.Image) -> List[Dict]:
        if not self.loaded:
            raise RuntimeError("Model 3 belum dimuat.")

        if not isinstance(image, Image.Image):
            raise TypeError(
                "Input Model 3 harus berupa PIL Image."
            )

        results = self.model.predict(
            source=image.convert("RGB"),
            conf=self.settings.MODEL3_CONF_THRESHOLD,
            imgsz=self.settings.MODEL3_IMAGE_SIZE,
            device=self.device,
            max_det=self.settings.MAX_LEAF_DETECTIONS,
            verbose=False,
        )

        detections: List[Dict] = []

        if not results:
            return detections

        result = results[0]
        boxes = result.boxes

        if boxes is None or len(boxes) == 0:
            return detections

        xyxy = boxes.xyxy.cpu().tolist()
        confidences = boxes.conf.cpu().tolist()
        class_ids = boxes.cls.cpu().tolist()

        for bbox, confidence, class_id in zip(
            xyxy,
            confidences,
            class_ids,
        ):
            class_index = int(class_id)

            if not 0 <= class_index < len(self.class_names):
                continue

            label = self.class_names[class_index]

            # Model 3 pada metadata ini hanya memiliki
            # satu kelas, yaitu leaf.
            if label.strip().lower() != "leaf":
                continue

            detections.append({
                "label": label,
                "display_label": "Daun",
                "confidence": round(float(confidence), 4),
                "bbox": [
                    float(value) for value in bbox
                ],
            })

        detections.sort(
            key=lambda item: item["confidence"],
            reverse=True,
        )

        return detections[:self.settings.MAX_LEAF_DETECTIONS]

    def describe(self) -> Dict:
        return {
            "loaded": self.loaded,
            "name": self.info.get(
                "model_name",
                "ChiliGuard Model 3",
            ),
            "task": "object_detection",
            "architecture": self.info.get(
                "architecture",
                "YOLO11n",
            ),
            "framework": self.info.get(
                "framework",
                "Ultralytics",
            ),
            "classes": self.class_names,
            "device": self.device,
        }
