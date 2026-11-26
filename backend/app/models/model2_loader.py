"""Model 2: klasifikasi penyakit daun cabai menggunakan EfficientNetV2-B0."""

from __future__ import annotations

import logging
from pathlib import Path
from typing import Dict, List, Optional

from PIL import Image

from app.config import Settings
from app.models.base_loader import (
    build_timm_classifier,
    build_transform,
    classify_all,
    default_input_size,
    extract_class_names,
    extract_display_names,
    get_any,
    get_checkpoint_path,
    is_healthy_label,
    load_info,
    load_weights,
    resolve_device,
)

logger = logging.getLogger(__name__)


class Model2Loader:
    """Loader khusus EfficientNetV2-B0 berbasis timm."""

    def __init__(self, settings: Settings):
        self.settings = settings

        self.model = None
        self.info: Dict = {}

        self.class_names: List[str] = []
        self.display_names: Dict[str, str] = {}

        self.device = resolve_device(settings.DEVICE)

        self.transform = None
        self.format = "-"
        self.arch = "tf_efficientnetv2_b0.in1k"

        self.checkpoint_path: Optional[Path] = None

    @property
    def loaded(self) -> bool:
        return self.model is not None

    def load(self) -> None:
        """Memuat metadata, arsitektur, preprocessing, dan checkpoint."""

        # ======================================================
        # 1. VALIDASI LIBRARY
        # ======================================================

        try:
            import timm

        except ImportError as e:
            raise ImportError(
                "Library timm belum terpasang pada virtual "
                "environment backend.\n"
                "Jalankan:\n"
                "python -m pip install timm"
            ) from e

        logger.info(
            "Library timm ditemukan | versi=%s",
            timm.__version__,
        )

        # ======================================================
        # 2. LOAD DIRECTORY
        # ======================================================

        model_dir = Path(
            self.settings.resolve_dir(
                self.settings.MODEL2_DIR
            )
        ).resolve()

        metadata_path = model_dir / "model_info2.json"

        logger.info(
            "Memuat metadata Model 2: %s",
            metadata_path,
        )

        self.info = load_info(
            model_dir,
            "model_info2.json",
        )

        logger.info(
            "Metadata Model 2 berhasil dibaca | keys=%s",
            list(self.info.keys()),
        )

        # ======================================================
        # 3. LOAD CLASS NAMES
        # ======================================================

        self.class_names = extract_class_names(self.info)

        if not self.class_names:
            raise ValueError(
                "Daftar kelas Model 2 tidak ditemukan "
                "di model_info2.json."
            )

        self.display_names = extract_display_names(self.info)

        num_classes = len(self.class_names)

        metadata_num_classes = get_any(
            self.info,
            ["num_classes"],
        )

        if metadata_num_classes is not None:
            if int(metadata_num_classes) != num_classes:
                raise ValueError(
                    "Jumlah num_classes pada metadata tidak cocok "
                    "dengan class_names.\n"
                    f"Metadata: {metadata_num_classes}\n"
                    f"Class names: {num_classes}"
                )

        logger.info(
            "Kelas Model 2: %s",
            self.class_names,
        )

        # ======================================================
        # 4. LOAD ARCHITECTURE
        # ======================================================

        self.arch = str(
            get_any(
                self.info,
                [
                    "architecture",
                    "arch",
                    "model_name",
                    "backbone",
                    "model",
                ],
                "tf_efficientnetv2_b0.in1k",
            )
        ).strip()

        library = str(
            get_any(
                self.info,
                ["library", "framework", "source"],
                "timm",
            )
        ).lower()

        if library != "timm":
            raise ValueError(
                "Model 2 dilatih menggunakan timm, tetapi "
                f"metadata menunjukkan library='{library}'."
            )

        logger.info(
            "Arsitektur Model 2: %s",
            self.arch,
        )

        # ======================================================
        # 5. BUILD IMAGE TRANSFORM
        # ======================================================

        size = get_any(
            self.info,
            [
                "input_size",
                "img_size",
                "image_size",
                "resolution",
            ],
        )

        if size is None:
            size = default_input_size(self.arch)

        mean = get_any(
            self.info,
            ["mean"],
        )

        std = get_any(
            self.info,
            ["std"],
        )

        self.transform = build_transform(
            size=size,
            mean=mean,
            std=std,
        )

        logger.info(
            "Preprocessing Model 2 siap | input_size=%s",
            size,
        )

        # ======================================================
        # 6. CHECKPOINT PATH
        # ======================================================

        self.checkpoint_path = get_checkpoint_path(
            model_dir,
            self.info,
        )

        logger.info(
            "Checkpoint Model 2: %s",
            self.checkpoint_path,
        )

        # ======================================================
        # 7. BUILD TIMM MODEL
        # ======================================================

        builders = [
            (
                "timm",
                lambda: build_timm_classifier(
                    self.arch,
                    num_classes,
                ),
            )
        ]

        # ======================================================
        # 8. LOAD CHECKPOINT
        # ======================================================

        self.model, self.format = load_weights(
            model_path=self.checkpoint_path,
            device=self.device,
            builders=builders,
        )

        self.model.eval()

        # ======================================================
        # 9. VALIDATE MODEL OUTPUT
        # ======================================================

        logger.info(
            "Model 2 berhasil dimuat | "
            "arsitektur=%s | kelas=%s | "
            "format=%s | device=%s | checkpoint=%s",
            self.arch,
            num_classes,
            self.format,
            self.device,
            self.checkpoint_path,
        )

    # ==========================================================
    # DISPLAY LABEL
    # ==========================================================

    def display(self, label: str) -> str:
        return self.display_names.get(
            label,
            label.replace("_", " ").title(),
        )

    # ==========================================================
    # PREDICTION
    # ==========================================================

        # ==========================================================
    # PREDICTION
    # ==========================================================

    def predict(
        self,
        image: Image.Image,
        top_k: int = 3,
    ) -> Dict:
        """Mengklasifikasikan daun dan mengembalikan probabilitas semua kelas."""

        if not self.loaded:
            raise RuntimeError("Model 2 belum dimuat.")

        if self.transform is None:
            raise RuntimeError(
                "Transform Model 2 belum disiapkan."
            )

        if not isinstance(image, Image.Image):
            raise TypeError(
                "Input gambar harus berupa PIL Image."
            )

        ranked = classify_all(
            model=self.model,
            transform=self.transform,
            device=self.device,
            image=image,
            num_classes=len(self.class_names),
        )

        if not ranked:
            raise RuntimeError(
                "Model 2 tidak menghasilkan prediksi."
            )

        probabilities = []

        for idx, probability in ranked:
            if idx >= len(self.class_names):
                raise ValueError(
                    f"Index kelas {idx} tidak tersedia dalam metadata."
                )

            label = self.class_names[idx]

            probabilities.append({
                "label": label,
                "display_name": self.display(label),
                "confidence": round(float(probability), 4),
                "is_healthy": is_healthy_label(label),
            })

        best = probabilities[0]

        k = max(1, min(int(top_k), len(probabilities)))

        return {
            "label": best["label"],
            "display_name": best["display_name"],
            "confidence": best["confidence"],
            "is_healthy": best["is_healthy"],
            "top_k": probabilities[:k],
            "probabilities": probabilities,
        }
    # ==========================================================
    # MODEL INFORMATION
    # ==========================================================

    def describe(self) -> Dict:
        return {
            "loaded": self.loaded,
            "name": self.info.get(
                "model_name",
                "EfficientNetV2-B0",
            ),
            "task": "classification",
            "architecture": self.arch,
            "format": self.format,
            "classes": self.class_names,
            "num_classes": len(self.class_names),
            "device": str(self.device),
        }