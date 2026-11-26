
"""Pipeline prediksi ChiliGuard AI: Model 1 + Model 2 + Model 3."""

from __future__ import annotations

import threading
import time
import uuid
from collections import Counter
from datetime import datetime, timezone
from typing import Dict, List

from PIL import Image

from app.config import Settings
from app.models.model1_loader import Model1Loader
from app.models.model2_loader import Model2Loader
from app.models.model3_loader import Model3Loader
from app.services.image_processing import (
    crop_with_padding,
    normalize_bbox,
)
from app.services.recommendation_service import RecommendationService


STATUS_LABELS = {
    "healthy": "Sehat",
    "warning": "Terindikasi Terdampak",
    "critical": "Terindikasi Terdampak",
    "unknown": "Belum Dianalisis",
}

DISEASE_RISK_THRESHOLD = 0.60
CRITICAL_RISK_THRESHOLD = 0.80

class PredictionService:

    def __init__(
        self,
        model1: Model1Loader,
        model2: Model2Loader,
        model3: Model3Loader,
        recommender: RecommendationService,
        settings: Settings,
    ):
        self.model1 = model1
        self.model2 = model2
        self.model3 = model3
        self.recommender = recommender
        self.settings = settings

        self._lock = threading.Lock()

    @staticmethod
    def _valid_bbox(
        bbox,
        width: int,
        height: int,
    ) -> bool:
        if not isinstance(bbox, (list, tuple)) or len(bbox) != 4:
            return False

        try:
            x1, y1, x2, y2 = [
                float(value) for value in bbox
            ]
        except (TypeError, ValueError):
            return False

        return (
            0 <= x1 < x2 <= width
            and 0 <= y1 < y2 <= height
        )

    def predict(
        self,
        image: Image.Image,
        realtime: bool = False,
    ) -> Dict:

        if not isinstance(image, Image.Image):
            raise TypeError(
                "Input harus berupa gambar PIL."
            )

        image = image.convert("RGB")

        if not self.model1.loaded:
            raise RuntimeError("Model 1 belum siap.")

        if not self.model3.loaded:
            raise RuntimeError("Model 3 belum siap.")

        run_model2 = (
            not realtime
            or self.settings.MODEL2_REALTIME_ENABLED
        )

        if run_model2 and not self.model2.loaded:
            raise RuntimeError(
                "Model 2 belum siap. Periksa metadata, checkpoint, "
                "dan instalasi timm."
            )

        started = time.perf_counter()

        width, height = image.size
        top_k = self.settings.TOP_K

        detections: List[Dict] = []
        diseases: List[Dict] = []

        analysis_mode = "none"

        with self._lock:

            # ==================================================
            # MODEL 1: DETEKSI FASE PERTUMBUHAN DAN BUAH
            # ==================================================

            model1_result = self.model1.predict(image)

            for det in model1_result.get("detections", []):
                bbox = tuple(
                    float(value)
                    for value in det["bbox"]
                )

                if not self._valid_bbox(
                    bbox,
                    width,
                    height,
                ):
                    continue

                label = str(det["label"])
                display_label = str(
                    det.get("display_label", label)
                )

                detections.append({
                    "label": label,
                    "display_label": display_label,
                    "confidence": float(det["confidence"]),
                    "is_leaf": False,
                    "bbox": normalize_bbox(
                        bbox,
                        width,
                        height,
                    ),
                    "disease": None,
                })

            # ==================================================
            # MODEL 3: DETEKSI SETIAP DAUN
            # ==================================================

            leaf_detections = self.model3.predict(image)

            for leaf_index, det in enumerate(
                leaf_detections,
                start=1,
            ):
                bbox = tuple(
                    float(value)
                    for value in det["bbox"]
                )

                if not self._valid_bbox(
                    bbox,
                    width,
                    height,
                ):
                    continue

                disease = None

                # ==============================================
                # MODEL 2: KLASIFIKASI SETIAP CROP DAUN
                # ==============================================

                if run_model2:
                    crop = crop_with_padding(
                        image=image,
                        bbox=bbox,
                        pad=0.10,
                    )

                    if crop.width >= 16 and crop.height >= 16:
                        disease = self.model2.predict(
                            crop,
                            top_k=top_k,
                        )

                        disease = {
                            **disease,
                            "leaf_index": leaf_index,
                            "bbox": normalize_bbox(
                                bbox,
                                width,
                                height,
                            ),
                        }

                        diseases.append(disease)

                detections.append({
                    "label": "leaf",
                    "display_label": f"Daun {leaf_index}",
                    "confidence": float(det["confidence"]),
                    "is_leaf": True,
                    "bbox": normalize_bbox(
                        bbox,
                        width,
                        height,
                    ),
                    "disease": disease,
                })

            if diseases:
                analysis_mode = "per_leaf"

        # ======================================================
        # RINGKASAN KESEHATAN DAUN
        # ======================================================

                # ======================================================
        # RINGKASAN KESEHATAN DAUN
        # ======================================================

        analyzed_count = len(diseases)

        healthy = []
        affected = []

        for item in diseases:
            probabilities = item.get("probabilities", [])
            healthy_probability = sum(
                float(p.get("confidence", 0.0))
                for p in probabilities
                if p.get("is_healthy", False)
            )
            disease_risk = max(0.0, min(1.0, 1.0 - healthy_probability))

            disease_candidates = [
                p for p in probabilities
                if not p.get("is_healthy", False)
            ]
            strongest_disease = (
                max(disease_candidates, key=lambda p: float(p.get("confidence", 0.0)))
                if disease_candidates else None
            )

            item["disease_risk"] = round(disease_risk, 4)
            item["disease_risk_percentage"] = round(disease_risk * 100, 1)
            item["assessment"] = (
                "affected" if disease_risk >= DISEASE_RISK_THRESHOLD else "healthy"
            )
            item["assessment_label"] = (
                "Terindikasi Terdampak"
                if item["assessment"] == "affected" else "Sehat"
            )
            item["is_confident"] = True
            item["likely_disease"] = strongest_disease

            if item["assessment"] == "affected":
                affected.append(item)
            else:
                healthy.append(item)

        healthy_count = len(healthy)
        affected_count = len(affected)
        uncertain_count = 0
        confident_count = analyzed_count

        average_disease_risk = (
            sum(float(item["disease_risk"]) for item in diseases) / analyzed_count
            if analyzed_count else None
        )

        # Rata-rata probabilitas setiap kelas dihitung lintas daun.
        # Ini adalah distribusi keluaran model, bukan prevalensi/diagnosis lapangan.
        class_probability_summary = []
        if analyzed_count:
            class_map = {}
            for item in diseases:
                for probability in item.get("probabilities", []):
                    label = str(probability.get("label", ""))
                    if not label:
                        continue
                    entry = class_map.setdefault(label, {
                        "label": label,
                        "display_name": probability.get("display_name", label),
                        "is_healthy": bool(probability.get("is_healthy", False)),
                        "total": 0.0,
                    })
                    entry["total"] += float(probability.get("confidence", 0.0))
            class_probability_summary = [
                {
                    "label": entry["label"],
                    "display_name": entry["display_name"],
                    "is_healthy": entry["is_healthy"],
                    "confidence": round(entry["total"] / analyzed_count, 4),
                }
                for entry in class_map.values()
            ]
            class_probability_summary.sort(
                key=lambda item: item["confidence"], reverse=True
            )

        if analyzed_count == 0:
            status = "unknown"
            score = None
        else:
            # Skor = rata-rata kesehatan semua daun. Status tanaman
            # mengikuti risiko tertinggi per daun agar satu daun
            # berisiko tinggi tidak tertutup oleh daun lain yang sehat.
            score = round((1.0 - average_disease_risk) * 100)
            maximum_leaf_risk = max(
                float(item["disease_risk"]) for item in diseases
            )
            if maximum_leaf_risk >= CRITICAL_RISK_THRESHOLD:
                status = "critical"
            elif affected_count > 0:
                status = "warning"
            else:
                status = "healthy"

        healthy_percentage = (
            round(100 * healthy_count / analyzed_count, 1)
            if analyzed_count else 0.0
        )
        affected_percentage = (
            round(100 * affected_count / analyzed_count, 1)
            if analyzed_count else 0.0
        )
        uncertain_percentage = 0.0

        primary = (
            max(affected, key=lambda item: float(item.get("disease_risk", 0)))
            if affected else None
        )

        primary_disease = None
        if primary:
            likely = primary.get("likely_disease") or primary
            primary_disease = {
                "label": likely.get("label", primary["label"]),
                "display_name": likely.get("display_name", primary["display_name"]),
                "confidence": float(likely.get("confidence", 0.0)),
                "is_healthy": False,
                "top_k": primary.get("top_k", []),
                "probabilities": primary.get("probabilities", []),
                "disease_risk": primary["disease_risk"],
                "disease_risk_percentage": primary["disease_risk_percentage"],
            }

        health = {
            "status": status,
            "status_label": STATUS_LABELS[status],
            "score": score,
            "analyzed_count": analyzed_count,
            "healthy_count": healthy_count,
            "affected_count": affected_count,
            "uncertain_count": uncertain_count,
            "confident_count": confident_count,
            "healthy_percentage": healthy_percentage,
            "affected_percentage": affected_percentage,
            "uncertain_percentage": uncertain_percentage,
            "disease_risk_percentage": (
                round(average_disease_risk * 100, 1)
                if average_disease_risk is not None else None
            ),
            "class_probability_summary": class_probability_summary,
            "threshold_percentage": round(DISEASE_RISK_THRESHOLD * 100),
            "analysis_mode": analysis_mode,
            "primary_disease": primary_disease,
        }

        # RINGKASAN PERTUMBUHAN DARI MODEL 1
        # ======================================================

        non_leaf = [
            item
            for item in detections
            if not item["is_leaf"]
        ]

        raw_counts = Counter(
            item["label"] for item in non_leaf
        )

        display_counts = Counter(
            item["display_label"] for item in non_leaf
        )

        if (
            model1_result.get("task") == "classification"
            and model1_result.get("classification")
        ):
            classification = model1_result["classification"]

            stage = classification["display_name"]
            stage_confidence = classification["confidence"]

            raw_counts = Counter({
                classification["label"]: 1
            })

            display_counts = Counter({
                classification["display_name"]: 1
            })

        elif non_leaf:
            stage_label = display_counts.most_common(1)[0][0]

            scores = [
                item["confidence"]
                for item in non_leaf
                if item["display_label"] == stage_label
            ]

            stage = stage_label
            stage_confidence = round(
                sum(scores) / len(scores),
                4,
            )

        else:
            stage = "Tidak terdeteksi"
            stage_confidence = None

        growth = {
            "stage": stage,
            "stage_confidence": stage_confidence,
            "total_objects": len(non_leaf),
            "counts": dict(display_counts),
        }

        # ======================================================
        # REKOMENDASI
        # ======================================================

        recommendation = self.recommender.build(
            diseases,
            dict(raw_counts),
            health.get("disease_risk_percentage"),
        )

        # ======================================================
        # HASIL AKHIR
        # ======================================================

        return {
            "success": True,
            "request_id": uuid.uuid4().hex[:12],
            "timestamp": datetime.now(
                timezone.utc
            ).isoformat(),
            "inference_ms": int(
                (time.perf_counter() - started) * 1000
            ),
            "image_width": width,
            "image_height": height,
            "detections": detections,
            "growth": growth,
            "health": health,
            "recommendation": recommendation,
        }
