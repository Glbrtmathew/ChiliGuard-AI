import 'package:flutter/material.dart';

import '../config/app_theme.dart';

/// Konten edukasi statis (tanpa backend) untuk fitur "Pengetahuan Cabai".
/// Angka bersifat perkiraan umum di lapangan; sesuaikan dengan kondisi lokal
/// dan anjuran penyuluh pertanian setempat.

class KnowledgeSection {
  const KnowledgeSection(this.heading, this.points);
  final String heading;
  final List<String> points;
}

class KnowledgeArticle {
  const KnowledgeArticle({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.accent,
    required this.minutes,
    required this.summary,
    required this.facts,
    required this.sections,
  });

  final String id, title, subtitle, category, summary;
  final IconData icon;
  final Color accent;
  final int minutes;
  final Map<String, String> facts;
  final List<KnowledgeSection> sections;
}

class ChiliFact {
  const ChiliFact(this.title, this.body);
  final String title, body;
}

class ScovilleItem {
  const ScovilleItem(this.name, this.shu, this.range);
  final String name;
  final double shu; // nilai tengah untuk panjang bar (skala log)
  final String range;
}

class CycleStep {
  const CycleStep(this.title, this.when, this.desc, this.icon);
  final String title, when, desc;
  final IconData icon;
}

class ChiliKnowledge {
  static const categories = ['Semua', 'Budidaya', 'Nutrisi', 'Penyakit', 'Hama', 'Panen', 'Varietas'];

  static const facts = [
    ChiliFact('Rasa pedas itu apa?',
        'Pedas berasal dari capsaicin. Zat ini paling banyak di plasenta (selaput putih tempat biji menempel), bukan di bijinya.'),
    ChiliFact('Burung kebal pedas',
        'Burung tidak peka terhadap capsaicin, sehingga mereka ikut menyebarkan biji cabai di alam liar.'),
    ChiliFact('Kaya vitamin C',
        'Cabai merah segar mengandung vitamin C yang lebih tinggi dibanding jeruk pada berat yang sama.'),
    ChiliFact('Skala Scoville',
        'Skala kepedasan dikembangkan oleh Wilbur Scoville pada 1912 dan kini diukur dengan HPLC dalam satuan SHU.'),
    ChiliFact('Bunga menyerbuk sendiri',
        'Bunga cabai umumnya bisa menyerbuk sendiri, namun bantuan angin dan serangga dapat meningkatkan hasil buah.'),
    ChiliFact('Suhu ideal',
        'Cabai tumbuh optimal pada suhu siang sekitar 24–28 °C. Suhu terlalu tinggi bisa membuat bunga rontok.'),
  ];

  static const scoville = [
    ScovilleItem('Jalapeño', 5000, '2.500 – 8.000 SHU'),
    ScovilleItem('Cabai merah keriting', 15000, '± 10.000 – 25.000 SHU'),
    ScovilleItem('Cabai rawit', 75000, '± 50.000 – 100.000 SHU'),
    ScovilleItem('Habanero', 225000, '100.000 – 350.000 SHU'),
    ScovilleItem('Carolina Reaper', 1600000, '± 1,6 juta SHU'),
  ];

  static const cycle = [
    CycleStep('Persemaian', '0 – 25 hari', 'Benih disemai hingga bibit memiliki 4–5 daun sejati.', Icons.grain_rounded),
    CycleStep('Pindah tanam', '± 25 – 30 HSS', 'Bibit dipindah ke bedengan pada sore hari atau saat teduh.', Icons.swap_vert_rounded),
    CycleStep('Vegetatif', '± 4 – 6 minggu', 'Fokus pada tumbuh batang & daun. Kebutuhan nitrogen tinggi.', Icons.park_rounded),
    CycleStep('Berbunga', '± 6 – 9 minggu', 'Bunga muncul. Tambah fosfor, kalium, kalsium, dan boron.', Icons.local_florist_rounded),
    CycleStep('Berbuah & panen', '± 75 – 100 HST', 'Buah membesar dan memerah; panen berulang tiap 3–5 hari.', Icons.shopping_basket_rounded),
  ];

  static const articles = <KnowledgeArticle>[
    KnowledgeArticle(
      id: 'mengenal',
      title: 'Mengenal Tanaman Cabai',
      subtitle: 'Asal, ciri, dan syarat tumbuh',
      category: 'Budidaya',
      icon: Icons.eco_rounded,
      accent: AppColors.primary,
      minutes: 3,
      summary:
          'Cabai (Capsicum) adalah tanaman semusim dari keluarga Solanaceae yang berasal dari Amerika Tengah dan Selatan. Di Indonesia, jenis yang paling umum adalah cabai merah besar/keriting dan cabai rawit.',
      facts: {'Famili': 'Solanaceae', 'Suhu ideal': '24–28 °C', 'pH tanah': '6,0–6,8', 'Cahaya': 'Penuh (6–8 jam)'},
      sections: [
        KnowledgeSection('Syarat tumbuh', [
          'Tanah gembur, kaya bahan organik, drainase baik, dan tidak tergenang.',
          'pH tanah ideal sekitar 6,0–6,8; tanah masam dapat dikoreksi dengan kapur pertanian/dolomit.',
          'Membutuhkan sinar matahari penuh minimal 6–8 jam per hari.',
          'Curah hujan sangat tinggi meningkatkan risiko jamur dan bakteri.',
        ]),
        KnowledgeSection('Ciri tanaman sehat', [
          'Daun hijau merata, tidak menggulung, tidak berbercak.',
          'Batang kokoh, ruas pendek, dan percabangan seimbang.',
          'Akar putih kekuningan dan tidak berbau busuk.',
        ]),
      ],
    ),
    KnowledgeArticle(
      id: 'persemaian',
      title: 'Persemaian & Pindah Tanam',
      subtitle: 'Bibit kuat sejak awal',
      category: 'Budidaya',
      icon: Icons.grain_rounded,
      accent: Color(0xFF8DD161),
      minutes: 4,
      summary:
          'Bibit yang sehat menentukan sebagian besar hasil panen. Persemaian yang baik menghasilkan tanaman seragam dan tahan stres saat dipindah.',
      facts: {'Lama semai': '3–4 minggu', 'Daun sejati': '4–5 helai', 'Media': 'Tanah + kompos 1:1'},
      sections: [
        KnowledgeSection('Langkah persemaian', [
          'Pilih benih bersertifikat dari varietas yang sesuai musim dan lahan.',
          'Rendam benih beberapa jam dalam air hangat untuk membantu perkecambahan.',
          'Semai pada media gembur steril (tanah halus + kompos/pupuk kandang matang).',
          'Jaga kelembapan, lindungi dari hujan deras dan sinar terik langsung.',
        ]),
        KnowledgeSection('Pindah tanam', [
          'Pindahkan saat bibit memiliki 4–5 daun sejati dan batang mulai kokoh.',
          'Lakukan sore hari atau saat teduh agar tidak layu.',
          'Jarak tanam umum ± 50–60 cm antar baris dan 50–70 cm dalam baris, sesuaikan varietas.',
          'Gunakan mulsa plastik hitam-perak untuk menekan gulma dan menjaga kelembapan.',
        ]),
      ],
    ),
    KnowledgeArticle(
      id: 'nutrisi',
      title: 'Pemupukan & Nutrisi',
      subtitle: 'Kenali gejala kekurangan hara',
      category: 'Nutrisi',
      icon: Icons.science_rounded,
      accent: Color(0xFF7CC4FF),
      minutes: 5,
      summary:
          'Kebutuhan hara berubah di setiap fase. Fase vegetatif butuh nitrogen lebih tinggi, sedangkan fase berbunga dan berbuah membutuhkan lebih banyak fosfor dan kalium.',
      facts: {'Vegetatif': 'N tinggi', 'Generatif': 'P & K tinggi', 'Kalsium': 'Cegah busuk ujung buah'},
      sections: [
        KnowledgeSection('Gejala kekurangan hara', [
          'Nitrogen: daun tua menguning merata, pertumbuhan lambat.',
          'Fosfor: daun keunguan, perakaran lemah.',
          'Kalium: tepi daun tua menguning/cokelat, buah kecil.',
          'Kalsium: ujung buah busuk (blossom end rot) dan pucuk muda terganggu.',
          'Magnesium: menguning di antara tulang daun tua.',
        ]),
        KnowledgeSection('Praktik pemupukan', [
          'Dasar: pupuk kandang/kompos matang sebelum tanam.',
          'Susulan bertahap setiap 1–2 minggu dengan dosis sesuai rekomendasi produk dan uji tanah.',
          'Hindari nitrogen berlebihan saat berbunga karena memicu daun lebat tetapi buah sedikit.',
          'Siram setelah memupuk agar tidak membakar akar.',
        ]),
      ],
    ),
    KnowledgeArticle(
      id: 'antraknosa',
      title: 'Antraknosa (Patek)',
      subtitle: 'Penyakit buah paling merugikan',
      category: 'Penyakit',
      icon: Icons.coronavirus_rounded,
      accent: AppColors.chili,
      minutes: 4,
      summary:
          'Disebabkan jamur Colletotrichum. Buah muncul bercak cekung cokelat-hitam yang melebar dan membusuk, terutama saat lembap dan hujan.',
      facts: {'Penyebab': 'Jamur', 'Bagian': 'Buah (kadang daun)', 'Pemicu': 'Lembap & hujan'},
      sections: [
        KnowledgeSection('Gejala', [
          'Bercak cekung melingkar berwarna cokelat hingga hitam pada buah.',
          'Pada kondisi lembap, muncul massa spora berwarna oranye/merah muda.',
          'Buah mengering dan keriput.',
        ]),
        KnowledgeSection('Pengendalian', [
          'Buang dan musnahkan buah yang terinfeksi, jangan dikomposkan.',
          'Atur jarak tanam dan pangkas agar sirkulasi udara baik.',
          'Gunakan fungisida sesuai label dan anjuran; rotasi bahan aktif.',
          'Pakai benih sehat dan lakukan rotasi tanaman non-Solanaceae.',
        ]),
      ],
    ),
    KnowledgeArticle(
      id: 'bercak',
      title: 'Bercak Daun & Layu',
      subtitle: 'Bercak daun, layu fusarium & bakteri',
      category: 'Penyakit',
      icon: Icons.healing_rounded,
      accent: Color(0xFFFFA45C),
      minutes: 4,
      summary:
          'Bercak daun (misalnya Cercospora) menurunkan kemampuan fotosintesis. Layu Fusarium dan layu bakteri menyerang pembuluh sehingga tanaman tiba-tiba layu.',
      facts: {'Bercak daun': 'Titik bulat ber-halo', 'Layu': 'Tanaman layu mendadak', 'Pencegahan': 'Drainase & rotasi'},
      sections: [
        KnowledgeSection('Mengenali', [
          'Bercak daun: bercak bulat cokelat dengan pusat keabuan, daun menguning lalu rontok.',
          'Layu: tanaman layu pada siang hari dan tidak pulih; batang bagian dalam dapat berubah cokelat.',
        ]),
        KnowledgeSection('Menangani', [
          'Cabut dan jauhkan tanaman layu dari kebun; jangan menanam solanaceae di lahan yang sama berturut-turut.',
          'Perbaiki drainase dan hindari penyiraman membasahi daun pada sore hari.',
          'Gunakan bahan aktif yang sesuai label untuk bercak daun; layu bakteri umumnya sulit disembuhkan sehingga fokus pada pencegahan.',
          'Disinfeksi alat pertanian secara berkala.',
        ]),
      ],
    ),
    KnowledgeArticle(
      id: 'virus',
      title: 'Virus Kuning & Keriting',
      subtitle: 'Ditularkan serangga vektor',
      category: 'Penyakit',
      icon: Icons.blur_on_rounded,
      accent: AppColors.amber,
      minutes: 3,
      summary:
          'Virus (misalnya Gemini virus) ditularkan terutama oleh kutu kebul. Daun menguning, mengeriting, mengecil, dan tanaman kerdil. Tidak ada obat kuratif untuk virus.',
      facts: {'Vektor': 'Kutu kebul / kutu daun', 'Obat': 'Tidak ada', 'Kunci': 'Cegah vektor'},
      sections: [
        KnowledgeSection('Pencegahan', [
          'Gunakan bibit sehat dan semai di bawah kain kasa/net.',
          'Pasang perangkap kuning (yellow sticky trap) untuk memantau kutu kebul.',
          'Cabut tanaman bergejala berat agar tidak menjadi sumber penularan.',
          'Kendalikan gulma inang di sekitar lahan.',
        ]),
      ],
    ),
    KnowledgeArticle(
      id: 'hama',
      title: 'Hama Utama Cabai',
      subtitle: 'Thrips, kutu, tungau & lalat buah',
      category: 'Hama',
      icon: Icons.bug_report_rounded,
      accent: Color(0xFFFF8FB1),
      minutes: 5,
      summary:
          'Hama penghisap (thrips, kutu daun, tungau, kutu kebul) merusak pucuk dan menularkan virus. Lalat buah dan ulat merusak buah langsung.',
      facts: {'Thrips': 'Daun keperakan', 'Tungau': 'Daun keriting & mengecil', 'Lalat buah': 'Buah busuk & berlubang'},
      sections: [
        KnowledgeSection('Pengendalian terpadu (PHT)', [
          'Pantau rutin minimal 2 kali seminggu, periksa sisi bawah daun.',
          'Perangkap kuning/biru, perangkap atraktan untuk lalat buah.',
          'Jaga musuh alami seperti kumbang kepik dan laba-laba.',
          'Gunakan pestisida nabati (mis. neem) atau kimia secara bijak dan sesuai label bila ambang kerusakan terlampaui.',
          'Sanitasi: kumpulkan dan musnahkan buah jatuh/terserang.',
        ]),
      ],
    ),
    KnowledgeArticle(
      id: 'panen',
      title: 'Panen & Pascapanen',
      subtitle: 'Waktu panen & cara menyimpan',
      category: 'Panen',
      icon: Icons.shopping_basket_rounded,
      accent: Color(0xFFFF6B5E),
      minutes: 3,
      summary:
          'Panen pada tingkat kematangan yang tepat menjaga mutu dan harga jual. Cabai merah umumnya dipanen saat sebagian besar permukaan buah telah merah.',
      facts: {'Mulai panen': '± 75–100 HST', 'Interval': '3–5 hari', 'Simpan': 'Sejuk & kering'},
      sections: [
        KnowledgeSection('Panen', [
          'Petik bersama tangkai agar buah lebih awet.',
          'Panen pagi hari saat suhu sejuk.',
          'Pisahkan buah rusak/terserang dari buah sehat.',
        ]),
        KnowledgeSection('Pascapanen', [
          'Jangan dicuci sebelum disimpan; kelembapan mempercepat busuk.',
          'Simpan di tempat sejuk dengan sirkulasi udara baik.',
          'Sortir dan kelompokkan berdasarkan ukuran dan warna.',
        ]),
      ],
    ),
    KnowledgeArticle(
      id: 'varietas',
      title: 'Ragam Varietas Cabai',
      subtitle: 'Merah, keriting, rawit & lainnya',
      category: 'Varietas',
      icon: Icons.local_fire_department_rounded,
      accent: Color(0xFFFF8A3C),
      minutes: 3,
      summary:
          'Cabai besar, keriting, dan rawit memiliki karakter, tingkat kepedasan, dan kebutuhan budidaya berbeda. Pilih varietas sesuai lahan, musim, dan pasar.',
      facts: {'Cabai besar': 'Daging tebal', 'Keriting': 'Produktif, populer', 'Rawit': 'Sangat pedas'},
      sections: [
        KnowledgeSection('Perbandingan singkat', [
          'Cabai merah besar: buah lebar dan berdaging, rasa relatif sedang.',
          'Cabai merah keriting: buah ramping memanjang, produktivitas tinggi.',
          'Cabai rawit (Capsicum frutescens): buah kecil dengan tingkat kepedasan tinggi dan tahan relatif baik.',
          'Pertimbangkan ketahanan terhadap penyakit setempat saat memilih benih.',
        ]),
      ],
    ),
  ];

  /// Mencari artikel yang relevan dengan teks bebas (mis. nama penyakit dari AI).
  static KnowledgeArticle? relatedTo(String text) {
    final t = text.toLowerCase();
    bool has(List<String> k) => k.any(t.contains);
    String? id;
    if (has(['antrak', 'anthrac', 'patek'])) {
      id = 'antraknosa';
    } else if (has(['virus', 'kuning', 'yellow', 'keriting', 'curl', 'mosaic'])) {
      id = 'virus';
    } else if (has(['bercak', 'spot', 'layu', 'wilt', 'blight', 'cercospora', 'bacterial'])) {
      id = 'bercak';
    } else if (has(['hama', 'thrips', 'kutu', 'mite', 'tungau', 'aphid', 'whitefly'])) {
      id = 'hama';
    } else if (has(['nutrisi', 'defisiensi', 'deficien', 'nitrogen', 'potassium'])) {
      id = 'nutrisi';
    }
    if (id == null) return null;
    return articles.firstWhere((a) => a.id == id);
  }
}
