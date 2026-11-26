
"""Basis pengetahuan rekomendasi penanganan penyakit & tips pertumbuhan cabai (Bahasa Indonesia)."""

from __future__ import annotations

from typing import Dict, List

KNOWLEDGE: Dict[str, Dict] = {
    "healthy": {
        "title": "Tanaman Sehat",
        "severity": "none",
        "summary": "Daun terlihat sehat dan tidak ada tanda penyakit yang terdeteksi.",
        "treatment": [],
        "prevention": [
            "Lanjutkan penyiraman teratur pada pagi hari, hindari membasahi daun.",
            "Pupuk berimbang NPK sesuai fase tumbuh.",
            "Pantau tanaman minimal 2-3 kali seminggu.",
            "Jaga jarak tanam agar sirkulasi udara baik.",
        ],
    },
    "leaf_curl": {
        "title": "Keriting Daun (Leaf Curl)",
        "severity": "high",
        "summary": "Daun menggulung/keriting, umumnya akibat virus kuning (Gemini virus) yang ditularkan kutu kebul atau serangan thrips/tungau.",
        "treatment": [
            "Cabut dan musnahkan (bakar/kubur) tanaman yang sangat parah agar tidak menular.",
            "Kendalikan vektor: semprot insektisida berbahan aktif imidakloprid/abamektin sesuai dosis label.",
            "Pasang perangkap kuning (yellow sticky trap) di sekitar tanaman.",
            "Semprot nabati (mimba/neem oil) secara berkala sebagai pendukung.",
        ],
        "prevention": [
            "Gunakan bibit sehat dan varietas tahan virus.",
            "Gunakan mulsa perak/plastik hitam perak untuk mengusir kutu kebul.",
            "Bersihkan gulma inang di sekitar lahan.",
            "Lakukan rotasi tanaman dengan non-Solanaceae.",
        ],
    },
    "leaf_spot": {
        "title": "Bercak Daun (Leaf Spot)",
        "severity": "medium",
        "summary": "Muncul bercak coklat/hitam pada daun akibat jamur (Cercospora) atau bakteri, terutama saat lembap.",
        "treatment": [
            "Buang dan musnahkan daun yang bergejala.",
            "Semprot fungisida berbahan aktif mankozeb, klorotalonil, atau tembaga sesuai label.",
            "Kurangi kelembapan: perbaiki drainase dan jarak tanam.",
            "Ulangi penyemprotan tiap 7-10 hari jika cuaca masih lembap.",
        ],
        "prevention": [
            "Siram pada pangkal tanaman, bukan pada daun.",
            "Hindari pemupukan nitrogen berlebihan.",
            "Gunakan mulsa agar percikan tanah tidak menempel ke daun.",
            "Sanitasi alat dan lahan setelah panen.",
        ],
    },
    "whitefly": {
        "title": "Serangan Kutu Kebul (Whitefly)",
        "severity": "medium",
        "summary": "Kutu kebul menghisap cairan daun dan dapat menularkan virus kuning keriting.",
        "treatment": [
            "Semprot insektisida sistemik (imidakloprid/tiametoksam) atau insektisida nabati (mimba, sabun insektisida).",
            "Semprot bagian bawah daun, tempat kutu kebul bersembunyi.",
            "Pasang perangkap kuning perekat.",
            "Rotasi bahan aktif untuk mencegah resistensi.",
        ],
        "prevention": [
            "Gunakan mulsa perak untuk memantulkan cahaya.",
            "Tanam tanaman perangkap/pembatas (jagung/kemangi) di tepi lahan.",
            "Pantau bagian bawah daun secara rutin.",
        ],
    },
    "yellowish": {
        "title": "Daun Menguning (Yellowing)",
        "severity": "medium",
        "summary": "Daun menguning dapat disebabkan kekurangan unsur hara (N/Mg/Fe), kelebihan air, serangan hama, atau virus.",
        "treatment": [
            "Periksa drainase; kurangi penyiraman jika tanah terlalu basah.",
            "Berikan pupuk NPK seimbang + unsur mikro (Mg, Fe) atau pupuk daun.",
            "Periksa bagian bawah daun dan akar dari hama (kutu kebul, kutu daun, nematoda).",
            "Jika disertai keriting/mosaik, isolasi tanaman karena kemungkinan virus.",
        ],
        "prevention": [
            "Jaga pH tanah 6.0-6.8 (kapur dolomit bila asam).",
            "Tambahkan kompos/pupuk kandang matang untuk memperbaiki struktur tanah.",
            "Pastikan drainase baik.",
        ],
    },
    "anthracnose": {
        "title": "Antraknosa (Patek)",
        "severity": "high",
        "summary": "Penyakit jamur Colletotrichum, menyebabkan bercak cekung pada daun/buah.",
        "treatment": [
            "Petik dan musnahkan buah/daun terinfeksi.",
            "Semprot fungisida mankozeb, azoksistrobin, atau difenokonazol sesuai label.",
        ],
        "prevention": [
            "Gunakan benih sehat dan lakukan perlakuan benih.",
            "Hindari genangan dan kelembapan tinggi.",
            "Lakukan rotasi tanaman.",
        ],
    },
    "mosaic": {
        "title": "Virus Mosaik",
        "severity": "high",
        "summary": "Daun berpola belang hijau muda-tua dan cenderung mengerut, ditularkan kutu daun dan alat/tangan.",
        "treatment": [
            "Cabut dan musnahkan tanaman terinfeksi (tidak ada obat kuratif).",
            "Kendalikan kutu daun dengan insektisida/nabati.",
        ],
        "prevention": [
            "Cuci tangan dan sterilkan alat sebelum berpindah tanaman.",
            "Gunakan varietas tahan dan bibit bebas virus.",
        ],
    },
    "powdery_mildew": {
        "title": "Embun Tepung (Powdery Mildew)",
        "severity": "medium",
        "summary": "Lapisan putih seperti tepung pada permukaan daun akibat jamur.",
        "treatment": [
            "Semprot fungisida belerang atau heksakonazol sesuai label.",
            "Buang daun yang terserang parah.",
        ],
        "prevention": [
            "Perbaiki sirkulasi udara.",
            "Hindari pemupukan N berlebihan.",
        ],
    },
    "bacterial_spot": {
        "title": "Bercak Bakteri",
        "severity": "medium",
        "summary": "Bercak kecil berair berwarna gelap pada daun akibat Xanthomonas.",
        "treatment": [
            "Semprot bakterisida berbahan aktif tembaga.",
            "Buang bagian tanaman yang terinfeksi.",
        ],
        "prevention": [
            "Gunakan benih bersertifikat.",
            "Hindari penyiraman dari atas (overhead).",
        ],
    },
    "generic": {
        "title": "Gejala Penyakit Terdeteksi",
        "severity": "medium",
        "summary": "Terdeteksi kelainan pada daun. Lakukan pengamatan lanjutan dan konsultasikan dengan penyuluh pertanian.",
        "treatment": [
            "Isolasi/buang daun yang bergejala.",
            "Konsultasikan dengan penyuluh pertanian setempat untuk diagnosis pasti.",
        ],
        "prevention": [
            "Jaga kebersihan lahan.",
            "Pantau perkembangan gejala setiap hari.",
        ],
    },
}

KEYWORDS = [
    ("healthy", ("healthy", "sehat", "normal")),
    ("leaf_curl", ("curl", "keriting", "kriting")),
    ("leaf_spot", ("spot", "bercak", "cercospora")),
    ("whitefly", ("whitefly", "white fly", "kutu kebul", "kutu putih")),
    ("yellowish", ("yellow", "kuning", "chlorosis", "nutrition", "deficiency", "nutrient", "nutrition deficiency", "nutrition_deficiency")),
    ("anthracnose", ("anthracnose", "antraknosa", "patek")),
    ("mosaic", ("mosaic", "mosaik")),
    ("powdery_mildew", ("powdery", "embun tepung")),
    ("bacterial_spot", ("bacterial", "bakteri")),
]


def match_key(label: str) -> str:
    l = label.lower().replace("_", " ").replace("-", " ")

    for key, words in KEYWORDS:
        if any(w in l for w in words):
            return key

    return "generic"


class RecommendationService:
    def growth_tips(self, label_counts: Dict[str, int]) -> List[str]:
        tips: List[str] = []

        for raw, n in label_counts.items():
            l = raw.lower().replace("_", " ")

            if "leaf" in l or "daun" in l:
                continue

            if any(k in l for k in ("unripe", "mentah", "muda", "green", "hijau")):
                tips.append(
                    f"{n} buah muda terdeteksi: beri pupuk kalium (K) agar buah membesar dan sehat."
                )
            elif any(k in l for k in ("ripe", "matang", "merah", "red")):
                tips.append(
                    f"{n} buah matang terdeteksi: panen segera pada pagi hari untuk menjaga kualitas dan merangsang buah baru."
                )
            elif any(k in l for k in ("flower", "bunga")):
                tips.append(
                    f"{n} bunga terdeteksi: jaga kecukupan air & fosfor (P), waspadai thrips yang membuat bunga rontok."
                )
            elif any(k in l for k in ("seedling", "bibit")):
                tips.append(
                    f"{n} bibit terdeteksi: lindungi dari sinar terik dan jaga kelembapan media tanam."
                )
            elif any(k in l for k in ("vegetative", "vegetatif")):
                tips.append(
                    "Fase vegetatif: berikan pupuk nitrogen (N) secukupnya untuk pertumbuhan batang & daun."
                )
            elif any(k in l for k in ("fruit", "buah")):
                tips.append(
                    f"{n} buah terdeteksi: pantau perkembangan buah dan serangan lalat buah."
                )

        return tips

    def build(
        self,
        diseases: List[Dict],
        label_counts: Dict[str, int],
        disease_risk_percentage: float | None = None,
    ) -> Dict:
        tips = self.growth_tips(label_counts)

        if not diseases:
            return {
                "title": "Belum Ada Hasil Analisis",
                "severity": "none",
                "summary": (
                    "Arahkan kamera ke daun cabai dengan "
                    "pencahayaan cukup agar dapat dianalisis."
                ),
                "treatment": [],
                "prevention": [],
                "growth_tips": tips,
            }

        affected = [
            item
            for item in diseases
            if item.get("assessment") == "affected"
        ]

        healthy = [
            item
            for item in diseases
            if item.get("assessment") == "healthy"
        ]

        uncertain = [
            item
            for item in diseases
            if item.get("assessment") == "uncertain"
        ]

        if affected:
            primary = max(
                affected,
                key=lambda item: float(item.get("disease_risk", 0)),
            )
            likely = primary.get("likely_disease") or primary
            data = KNOWLEDGE[match_key(likely["label"])]

            return {
                "title": data["title"],
                "severity": data["severity"],
                "summary": (
                    f"{data['summary']} "
                    f"Rata-rata risiko penyakit pada daun yang dianalisis "
                    f"adalah {disease_risk_percentage:.1f}%."
                    if disease_risk_percentage is not None
                    else data["summary"]
                ),
                "treatment": list(data["treatment"]),
                "prevention": list(data["prevention"]),
                "growth_tips": tips,
            }

        if healthy and not uncertain:
            data = KNOWLEDGE["healthy"]

            return {
                "title": data["title"],
                "severity": data["severity"],
                "summary": (
                    f"{data['summary']} "
                    f"Rata-rata risiko penyakit pada daun yang dianalisis "
                    f"adalah {disease_risk_percentage:.1f}%."
                    if disease_risk_percentage is not None
                    else data["summary"]
                ),
                "treatment": list(data["treatment"]),
                "prevention": list(data["prevention"]),
                "growth_tips": tips,
            }

        data = KNOWLEDGE["healthy"]
        return {
            "title": "Sehat",
            "severity": "low",
            "summary": (
                "Risiko penyakit rata-rata berada di bawah ambang 60%. "
                "Belum ada indikasi risiko yang melewati ambang pemantauan. "
                "Ini merupakan hasil skrining awal AI, bukan jaminan tanaman bebas penyakit."
            ),
            "treatment": [],
            "prevention": list(data["prevention"]),
            "growth_tips": tips,
        }
