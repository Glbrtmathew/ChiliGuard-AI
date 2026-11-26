"""Utilitas bersama untuk memuat model, membaca metadata,
mempersiapkan gambar, dan menjalankan klasifikasi.
"""

from __future__ import annotations

import json
import logging
import re

from pathlib import Path
from typing import (
    Any,
    Callable,
    Dict,
    List,
    Sequence,
    Tuple,
)

import torch

from PIL import Image
from torch import nn
from torchvision import models, transforms

logger = logging.getLogger(__name__)


# ==============================================================
# DEVICE
# ==============================================================

def resolve_device(pref: str = "auto") -> torch.device:
    """Menentukan device untuk inference."""

    pref = (pref or "auto").lower()

    if pref != "auto":
        device = torch.device(pref)

        if device.type == "cuda" and not torch.cuda.is_available():
            raise RuntimeError(
                "CUDA diminta, tetapi CUDA tidak tersedia."
            )

        if device.type == "mps":
            if not (
                getattr(torch.backends, "mps", None)
                and torch.backends.mps.is_available()
            ):
                raise RuntimeError(
                    "MPS diminta, tetapi tidak tersedia."
                )

        return device

    if torch.cuda.is_available():
        return torch.device("cuda")

    if (
        getattr(torch.backends, "mps", None)
        and torch.backends.mps.is_available()
    ):
        return torch.device("mps")

    return torch.device("cpu")


# ==============================================================
# MODEL INFO
# ==============================================================

def load_info(model_dir: Path, info_filename: str) -> Dict:
    """Membaca metadata JSON model."""

    model_dir = Path(model_dir).resolve()
    path = model_dir / info_filename

    if not path.is_file():
        raise FileNotFoundError(
            f"Metadata tidak ditemukan: {path}"
        )

    try:
        with open(path, "r", encoding="utf-8") as file:
            info = json.load(file)

    except json.JSONDecodeError as e:
        raise ValueError(
            f"Format JSON tidak valid: {path}: {e}"
        ) from e

    if not isinstance(info, dict):
        raise ValueError(
            f"Metadata harus berupa JSON object: {path}"
        )

    return info


def get_checkpoint_path(
    model_dir: Path,
    info: Dict,
) -> Path:
    """Mengambil lokasi checkpoint berdasarkan metadata."""

    model_dir = Path(model_dir).resolve()

    if not isinstance(info, dict):
        raise TypeError(
            "Metadata model harus berupa dictionary."
        )

    filename = info.get("checkpoint_file")

    if not filename:
        raise ValueError(
            "checkpoint_file tidak ditemukan dalam metadata.\n"
            f"Folder model: {model_dir}\n"
            f"Metadata keys: {list(info.keys())}"
        )

    checkpoint_name = Path(str(filename))

    if (
        checkpoint_name.is_absolute()
        or len(checkpoint_name.parts) != 1
        or str(filename) in (".", "..")
    ):
        raise ValueError(
            "checkpoint_file harus berupa nama file saja."
        )

    checkpoint_path = (model_dir / checkpoint_name).resolve()

    if not checkpoint_path.is_relative_to(model_dir):
        raise ValueError(
            "Lokasi checkpoint berada di luar folder model."
        )

    if not checkpoint_path.is_file():
        raise FileNotFoundError(
            f"Checkpoint tidak ditemukan: {checkpoint_path}"
        )

    return checkpoint_path


def get_any(
    info: Dict,
    keys: Sequence[str],
    default: Any = None,
) -> Any:
    """Mencari key di level atas atau satu level dictionary."""

    for key in keys:
        if key in info and info[key] is not None:
            return info[key]

    for value in info.values():
        if isinstance(value, dict):
            for key in keys:
                if key in value and value[key] is not None:
                    return value[key]

    return default


# ==============================================================
# CLASS METADATA
# ==============================================================

def extract_class_names(info: Dict) -> List[str]:
    """Mengambil daftar nama kelas dari metadata."""

    keys = (
        "class_names",
        "classes",
        "labels",
        "categories",
        "idx_to_class",
        "id2label",
        "class_to_idx",
        "label2id",
        "names",
    )

    for key in keys:
        value = get_any(info, [key])

        if value is None:
            continue

        if isinstance(value, list):

            if value and isinstance(value[0], dict):
                names = [
                    str(
                        item.get(
                            "name",
                            item.get("label", ""),
                        )
                    )
                    for item in value
                ]

                if all(names):
                    return names

                continue

            return [str(item) for item in value]

        if isinstance(value, dict) and value:
            items = list(value.items())

            # {"0": "class_a", "1": "class_b"}
            if all(
                str(k).lstrip("-").isdigit()
                for k, _ in items
            ):
                return [
                    str(name)
                    for _, name in sorted(
                        items,
                        key=lambda item: int(item[0]),
                    )
                ]

            # {"class_a": 0, "class_b": 1}
            if all(
                isinstance(v, int) and not isinstance(v, bool)
                for _, v in items
            ):
                return [
                    str(name)
                    for name, _ in sorted(
                        items,
                        key=lambda item: item[1],
                    )
                ]

    return []


def extract_display_names(info: Dict) -> Dict[str, str]:
    """Mengambil nama tampilan kelas."""

    value = get_any(
        info,
        ["display_names", "display_name_map"],
    )

    if isinstance(value, dict):
        return {
            str(key): str(label)
            for key, label in value.items()
        }

    return {}


def is_healthy_label(label: str) -> bool:
    """Memeriksa apakah label menunjukkan tanaman sehat."""

    normalized = label.lower()

    return (
        "healthy" in normalized
        or "sehat" in normalized
        or "normal" in normalized
    )


# ==============================================================
# EFFICIENTNET ARCHITECTURE
# ==============================================================

EFFNET_INPUT = {
    "b0": 224,
    "b1": 240,
    "b2": 260,
    "b3": 300,
    "b4": 380,
    "b5": 456,
    "b6": 528,
    "b7": 600,
    "v2_s": 384,
    "v2_m": 480,
    "v2_l": 480,
}


def normalize_effnet_name(arch: str) -> str:
    """Menormalkan nama EfficientNet untuk torchvision."""

    arch = (
        str(arch)
        .lower()
        .replace("-", "_")
        .replace(" ", "_")
    )

    match = re.search(
        r"efficientnet_?v2_?([sml])",
        arch,
    )

    if match:
        return f"efficientnet_v2_{match.group(1)}"

    match = re.search(
        r"efficientnet_?b(\d)",
        arch,
    )

    if match:
        return f"efficientnet_b{match.group(1)}"

    return arch


def default_input_size(arch: str) -> int:
    """Menentukan ukuran input berdasarkan arsitektur."""

    original = str(arch).lower()
    normalized = normalize_effnet_name(original)

    match = re.search(
        r"efficientnetv2_b(\d)",
        original,
    )

    if match:
        return EFFNET_INPUT.get(
            f"b{match.group(1)}",
            224,
        )

    match = re.search(
        r"efficientnetv2_([sml])",
        original,
    )

    if match:
        return EFFNET_INPUT.get(
            f"v2_{match.group(1)}",
            224,
        )

    for key, size in EFFNET_INPUT.items():
        if normalized.endswith(key):
            return size

    return 224


# ==============================================================
# TORCHVISION CLASSIFIER
# ==============================================================
# Tetap dipertahankan untuk kebutuhan model lain.
# Model 2 menggunakan timm, bukan fungsi ini.
# ==============================================================

def build_torchvision_classifier(
    arch: str,
    num_classes: int,
) -> nn.Module:

    arch = normalize_effnet_name(arch)

    if num_classes <= 0:
        raise ValueError(
            "num_classes harus lebih besar dari 0."
        )

    if arch.startswith("efficientnet"):

        if not hasattr(models, arch):
            raise ValueError(
                f"Arsitektur torchvision tidak ditemukan: {arch}"
            )

        model = getattr(models, arch)(weights=None)

        model.classifier[1] = nn.Linear(
            model.classifier[1].in_features,
            num_classes,
        )

    elif arch.startswith(("resnet", "resnext")):

        if not hasattr(models, arch):
            raise ValueError(
                f"Arsitektur torchvision tidak ditemukan: {arch}"
            )

        model = getattr(models, arch)(weights=None)

        model.fc = nn.Linear(
            model.fc.in_features,
            num_classes,
        )

    elif arch == "mobilenet_v2":

        model = models.mobilenet_v2(weights=None)

        model.classifier[1] = nn.Linear(
            model.classifier[1].in_features,
            num_classes,
        )

    elif arch in (
        "mobilenet_v3_large",
        "mobilenet_v3_small",
    ):

        model = getattr(models, arch)(weights=None)

        model.classifier[3] = nn.Linear(
            model.classifier[3].in_features,
            num_classes,
        )

    else:
        raise ValueError(
            f"Arsitektur torchvision '{arch}' belum didukung."
        )

    return model


# ==============================================================
# TIMM CLASSIFIER
# ==============================================================

def build_timm_classifier(
    arch: str,
    num_classes: int,
) -> nn.Module:
    """Membuat model menggunakan arsitektur asli timm."""

    try:
        import timm

    except ImportError as e:
        raise ImportError(
            "Library timm belum terpasang. "
            "Jalankan: python -m pip install timm"
        ) from e

    if num_classes <= 0:
        raise ValueError(
            "num_classes harus lebih besar dari 0."
        )

    arch = str(arch).strip()

    try:
        model = timm.create_model(
            arch,
            pretrained=False,
            num_classes=num_classes,
        )

    except Exception as e:
        raise RuntimeError(
            f"Gagal membuat arsitektur timm '{arch}': {e}"
        ) from e

    logger.info(
        "Arsitektur timm dibuat | %s | classes=%s",
        arch,
        num_classes,
    )

    return model


# ==============================================================
# CHECKPOINT / STATE DICT
# ==============================================================

def _strip_prefixes(
    state: Dict,
) -> List[Tuple[str, Dict]]:
    """Membuat variasi state_dict tanpa prefix training."""

    prefixes = (
        "module.",
        "model.",
        "module.model.",
        "net.",
        "model.module.",
    )

    variants = [
        ("asli", state),
    ]

    for prefix in prefixes:

        if any(
            isinstance(key, str) and key.startswith(prefix)
            for key in state
        ):
            stripped = {
                (
                    key[len(prefix):]
                    if isinstance(key, str)
                    and key.startswith(prefix)
                    else key
                ): value
                for key, value in state.items()
            }

            variants.append(
                (f"tanpa '{prefix}'", stripped)
            )

    combined = {}

    for key, value in state.items():
        new_key = key

        changed = True

        while changed:
            changed = False

            for prefix in prefixes:

                if (
                    isinstance(new_key, str)
                    and new_key.startswith(prefix)
                ):
                    new_key = new_key[len(prefix):]
                    changed = True

        combined[new_key] = value

    if list(combined.keys()) != list(state.keys()):
        variants.append(
            ("prefix gabungan dihapus", combined)
        )

    unique = []
    seen = set()

    for name, variant in variants:
        signature = tuple(variant.keys())

        if signature not in seen:
            seen.add(signature)
            unique.append((name, variant))

    return unique


def _extract_state_dict(obj: Any) -> Any:
    """Mengambil state_dict dari berbagai format checkpoint."""

    if isinstance(obj, nn.Module):
        return obj

    if not isinstance(obj, dict):
        raise ValueError(
            "Isi checkpoint bukan dictionary atau nn.Module."
        )

    possible_keys = (
        "model_state_dict",
        "state_dict",
        "model",
        "net",
        "weights",
    )

    for key in possible_keys:

        value = obj.get(key)

        if isinstance(value, (dict, nn.Module)):
            return _extract_state_dict(value)

    if not obj:
        raise ValueError(
            "Checkpoint state_dict kosong."
        )

    tensor_count = sum(
        1
        for value in obj.values()
        if isinstance(value, (torch.Tensor, nn.Parameter))
    )

    if tensor_count == 0:
        raise ValueError(
            "Tidak ditemukan tensor dalam checkpoint state_dict."
        )

    return obj


def load_weights(
    model_path: Path,
    device: torch.device,
    builders: Sequence[
        Tuple[str, Callable[[], nn.Module]]
    ],
) -> Tuple[nn.Module, str]:
    """
    Memuat checkpoint dalam format:
    - TorchScript
    - Full model
    - model_state_dict
    - state_dict
    - state_dict langsung
    """

    model_path = Path(model_path)

    if not model_path.is_file():
        raise FileNotFoundError(
            f"File model tidak ditemukan: {model_path}"
        )

    # ==========================================================
    # 1. COBA TORCHSCRIPT
    # ==========================================================

    try:
        model = torch.jit.load(
            str(model_path),
            map_location=device,
        )

        model.eval()

        logger.info(
            "Checkpoint berhasil dimuat sebagai TorchScript: %s",
            model_path,
        )

        return model, "torchscript"

    except Exception as e:
        logger.debug(
            "Checkpoint bukan TorchScript: %s",
            e,
        )

    # ==========================================================
    # 2. LOAD PYTORCH CHECKPOINT
    # ==========================================================

    try:
        checkpoint = torch.load(
            str(model_path),
            map_location="cpu",
            weights_only=False,
        )

    except TypeError:
        checkpoint = torch.load(
            str(model_path),
            map_location="cpu",
        )

    except Exception as e:
        raise RuntimeError(
            f"Gagal membaca checkpoint: {model_path}\n{e}"
        ) from e

    if isinstance(checkpoint, nn.Module):

        return (
            checkpoint.to(device).eval(),
            "full_model",
        )

    # ==========================================================
    # 3. EXTRACT STATE DICT
    # ==========================================================

    state = _extract_state_dict(checkpoint)

    if isinstance(state, nn.Module):

        return (
            state.to(device).eval(),
            "full_model",
        )

    variants = _strip_prefixes(state)

    errors: List[str] = []

    # ==========================================================
    # 4. BUILD MODEL + LOAD WEIGHTS
    # ==========================================================

    for builder_name, builder in builders:

        for variant_name, state_variant in variants:

            try:
                model = builder()

                model.load_state_dict(
                    state_variant,
                    strict=True,
                )

                model = model.to(device)
                model.eval()

                logger.info(
                    "Checkpoint berhasil dimuat | "
                    "builder=%s | variant=%s",
                    builder_name,
                    variant_name,
                )

                return (
                    model,
                    f"state_dict[{builder_name}/{variant_name}]",
                )

            except Exception as e:

                errors.append(
                    f"[{builder_name}/{variant_name}] "
                    f"{type(e).__name__}: {str(e)[:400]}"
                )

    raise RuntimeError(
        "Checkpoint tidak cocok dengan arsitektur yang tersedia.\n"
        "Periksa arsitektur training, jumlah kelas, "
        "dan format checkpoint.\n\n"
        + "\n".join(errors[:10])
    )


# ==============================================================
# IMAGE PREPROCESSING
# ==============================================================

def build_transform(
    size,
    mean=None,
    std=None,
) -> transforms.Compose:
    """Membuat preprocessing gambar untuk klasifikasi."""

    if isinstance(size, int):

        height, width = size, size

    elif isinstance(size, (list, tuple)) and len(size) >= 2:

        height = int(size[0])
        width = int(size[1])

    else:
        raise ValueError(
            "Ukuran gambar harus integer atau list/tuple."
        )

    if height <= 0 or width <= 0:
        raise ValueError(
            "Ukuran gambar harus lebih besar dari 0."
        )

    mean = (
        mean
        if mean is not None
        else [0.485, 0.456, 0.406]
    )

    std = (
        std
        if std is not None
        else [0.229, 0.224, 0.225]
    )

    if len(mean) != 3 or len(std) != 3:
        raise ValueError(
            "mean dan std harus memiliki tiga nilai RGB."
        )

    if any(float(value) <= 0 for value in std):
        raise ValueError(
            "Semua nilai std harus lebih besar dari 0."
        )

    return transforms.Compose(
        [
            transforms.Resize(
                (height, width),
            ),
            transforms.ToTensor(),
            transforms.Normalize(
                mean=[float(value) for value in mean],
                std=[float(value) for value in std],
            ),
        ]
    )


# ==============================================================
# CLASSIFICATION INFERENCE
# ==============================================================

@torch.inference_mode()
def classify(
    model: nn.Module,
    transform: transforms.Compose,
    device: torch.device,
    image: Image.Image,
    num_classes: int,
    top_k: int = 3,
) -> List[Tuple[int, float]]:
    """Menjalankan inference klasifikasi dan mengembalikan top-k."""

    if num_classes <= 0:
        raise ValueError(
            "num_classes harus lebih besar dari 0."
        )

    if top_k <= 0:
        raise ValueError(
            "top_k harus lebih besar dari 0."
        )

    if not isinstance(image, Image.Image):
        raise TypeError(
            "Input gambar harus berupa PIL Image."
        )

    model.eval()

    image_tensor = transform(
        image.convert("RGB")
    ).unsqueeze(0).to(device)

    output = model(image_tensor)

    if isinstance(output, (tuple, list)):
        output = output[0]

    if not isinstance(output, torch.Tensor):
        raise TypeError(
            "Output model harus berupa torch.Tensor."
        )

    if output.ndim != 2:
        raise ValueError(
            "Output klasifikasi harus berdimensi 2 "
            f"[batch, classes], tetapi menerima {tuple(output.shape)}."
        )

    if output.shape[1] != num_classes:
        raise ValueError(
            f"Jumlah output model ({output.shape[1]}) "
            f"tidak sama dengan jumlah kelas metadata ({num_classes})."
        )

    probabilities = torch.softmax(
        output,
        dim=1,
    )[0]

    k = min(
        top_k,
        num_classes,
        probabilities.numel(),
    )

    values, indices = torch.topk(
        probabilities,
        k,
    )

    return [
        (int(index), float(value))
        for value, index in zip(values, indices)
    ]

# ==============================================================
# FULL CLASSIFICATION PROBABILITIES
# ==============================================================

@torch.inference_mode()
def classify_all(
    model: nn.Module,
    transform: transforms.Compose,
    device: torch.device,
    image: Image.Image,
    num_classes: int,
) -> List[Tuple[int, float]]:
    """Mengembalikan probabilitas seluruh kelas, diurutkan tertinggi."""

    if num_classes <= 0:
        raise ValueError("num_classes harus lebih besar dari 0.")

    if not isinstance(image, Image.Image):
        raise TypeError("Input gambar harus berupa PIL Image.")

    model.eval()

    image_tensor = transform(
        image.convert("RGB")
    ).unsqueeze(0).to(device)

    output = model(image_tensor)

    if isinstance(output, (tuple, list)):
        output = output[0]

    if not isinstance(output, torch.Tensor):
        raise TypeError("Output model harus berupa torch.Tensor.")

    if output.ndim != 2:
        raise ValueError(
            f"Output klasifikasi harus [batch, classes], "
            f"tetapi menerima {tuple(output.shape)}."
        )

    if output.shape[1] != num_classes:
        raise ValueError(
            f"Output model memiliki {output.shape[1]} kelas, "
            f"sedangkan metadata memiliki {num_classes} kelas."
        )

    probabilities = torch.softmax(output, dim=1)[0]

    values, indices = torch.sort(
        probabilities,
        descending=True,
    )

    return [
        (int(index), float(value))
        for value, index in zip(values, indices)
    ]

