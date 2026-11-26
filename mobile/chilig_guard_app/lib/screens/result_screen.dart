import 'dart:io';

import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import '../core/data/chili_knowledge.dart';
import '../core/services/history_service.dart';
import '../models/prediction_result.dart';
import '../widgets/app_backdrop.dart';
import '../widgets/detection_overlay.dart';
import '../widgets/glass.dart';
import '../widgets/growth_card.dart';
import '../widgets/growth_journey_3d.dart';
import '../widgets/health_card.dart';
import 'knowledge_screen.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.imagePath, required this.result});
  final String imagePath;
  final PredictionResult result;

  @override
  Widget build(BuildContext context) {
    final file = File(imagePath);
    final rec = result.recommendation;
    final severityColor = AppColors.forSeverity(rec.severity);
    final related = ChiliKnowledge.relatedTo(
        '${rec.title} ${result.health.primaryDisease?.displayName ?? ''}');
    final top = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: AppBackdrop(
        child: ListView(
          padding: EdgeInsets.fromLTRB(16, top + 10, 16, 40),
          children: [
            // header
            Reveal(
              child: Row(children: [
                _RoundIcon(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
                const SizedBox(width: 14),
                const Expanded(child: Text('Hasil analisis', style: AppText.h1)),
                _RoundIcon(icon: Icons.close_rounded, onTap: () => Navigator.pop(context)),
              ]),
            ),
            const SizedBox(height: 18),

            // gambar hero
            Reveal(
              index: 1,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: Stack(children: [
                  file.existsSync()
                      ? AspectRatio(
                          aspectRatio: result.aspectRatio,
                          child: Stack(fit: StackFit.expand, children: [
                            Image.file(file,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const _ImageFallback()),
                            DetectionOverlay(detections: result.detections),
                          ]),
                        )
                      : const _ImageFallback(),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(16, 30, 16, 14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Colors.black.withValues(alpha: .65)],
                        ),
                      ),
                      child: Row(children: [
                        _MiniChip(
                            icon: Icons.bolt_rounded, text: '${result.inferenceMs} ms'),
                        const SizedBox(width: 8),
                        _MiniChip(
                            icon: Icons.center_focus_strong_rounded,
                            text: '${result.detections.length} objek'),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
            const SizedBox(height: 16),

            Reveal(index: 2, child: HealthCard(health: result.health)),
            if (result.health.analysisMode == 'full_image') ...[
              const SizedBox(height: 12),
              const Reveal(
                index: 3,
                child: _InfoNote(
                  text:
                      'Model kesehatan saat ini mengklasifikasikan seluruh gambar. Untuk hasil yang lebih relevan, gunakan foto close-up satu daun dengan fokus dan pencahayaan yang baik. Hasil AI tetap perlu diperiksa secara visual.',
                ),
              ),
            ],
            const SizedBox(height: 12),
            Reveal(index: 3, child: GrowthJourney3D(growth: result.growth)),
            const SizedBox(height: 12),
            Reveal(index: 4, child: GrowthCard(growth: result.growth)),
            const SizedBox(height: 12),

            // rekomendasi
            Reveal(
              index: 5,
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: severityColor.withValues(alpha: .15),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: severityColor.withValues(alpha: .3)),
                      ),
                      child: Icon(Icons.assignment_turned_in_outlined, color: severityColor),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('PANDUAN TINDAKAN', style: AppText.label),
                        SizedBox(height: 3),
                        Text('Rekomendasi perawatan', style: AppText.title),
                      ]),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: severityColor.withValues(alpha: .09),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: severityColor.withValues(alpha: .22)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(child: Text(rec.title, style: AppText.h2)),
                        _SeverityTag(label: _severityLabel(rec.severity), color: severityColor),
                      ]),
                      const SizedBox(height: 8),
                      Text(rec.summary,
                          style: const TextStyle(
                              fontSize: 12.5, height: 1.55, color: AppColors.muted)),
                    ]),
                  ),
                  _RecommendationSection(
                    title: 'Langkah penanganan',
                    subtitle: 'Yang dapat diperiksa atau dilakukan',
                    icon: Icons.healing_outlined,
                    color: AppColors.chili,
                    items: rec.treatment,
                    emptyText: 'Tidak ada tindakan khusus yang disarankan.',
                  ),
                  _RecommendationSection(
                    title: 'Pencegahan',
                    subtitle: 'Menjaga tanaman tetap sehat',
                    icon: Icons.shield_outlined,
                    color: AppColors.primary,
                    items: rec.prevention,
                    emptyText: 'Belum ada tips pencegahan.',
                  ),
                  _RecommendationSection(
                    title: 'Tips pertumbuhan',
                    subtitle: 'Sesuai fase tanaman yang terdeteksi',
                    icon: Icons.trending_up_rounded,
                    color: AppColors.blue,
                    items: rec.growthTips,
                    emptyText: 'Belum ada tips pertumbuhan untuk hasil ini.',
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Catatan: rekomendasi AI merupakan panduan awal, bukan diagnosis lapangan yang pasti.',
                    style: TextStyle(fontSize: 10.5, height: 1.45, color: AppColors.muted),
                  ),
                ]),
              ),
            ),

            // tautan ke pengetahuan (fitur baru)
            if (related != null) ...[
              const SizedBox(height: 12),
              Reveal(index: 6, child: _KnowledgeLink(article: related)),
            ],

            if (result.detections.any((d) => d.disease != null)) ...[
              const SizedBox(height: 12),
              Reveal(index: 7, child: _LeafDetails(detections: result.detections)),
              const SizedBox(height: 12),
              Reveal(index: 8, child: _PlantProbabilitySummary(health: result.health)),
            ],
            const SizedBox(height: 18),
            Center(
              child: Text(
                'Waktu proses ${result.inferenceMs} ms  •  ${formatDateTime(result.timestamp)}',
                style: const TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _severityLabel(String severity) {
    switch (severity) {
      case 'high':
        return 'Prioritas tinggi';
      case 'medium':
        return 'Perlu perhatian';
      case 'low':
        return 'Ringan';
      default:
        return 'Pemantauan';
    }
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Pressable(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: .09),
            border: Border.all(color: Colors.white.withValues(alpha: .16)),
          ),
          child: Icon(icon, size: 20, color: AppColors.text),
        ),
      );
}

class _MiniChip extends StatelessWidget {
  const _MiniChip({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: .18)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 13, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(text,
              style: const TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white)),
        ]),
      );
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();
  @override
  Widget build(BuildContext context) => Container(
        height: 200,
        color: Colors.white.withValues(alpha: .06),
        child: const Center(
            child: Icon(Icons.image_not_supported_outlined, size: 38, color: AppColors.muted)),
      );
}

class _InfoNote extends StatelessWidget {
  const _InfoNote({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: AppColors.amber.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.amber.withValues(alpha: .28)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.amber, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(color: Color(0xFFFFE3A6), fontSize: 11.5, height: 1.5)),
          ),
        ]),
      );
}

class _SeverityTag extends StatelessWidget {
  const _SeverityTag({required this.label, required this.color});
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .16),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
      );
}

class _RecommendationSection extends StatelessWidget {
  const _RecommendationSection({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.items,
    required this.emptyText,
  });
  final String title, subtitle, emptyText;
  final IconData icon;
  final Color color;
  final List<String> items;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: AppText.title),
                Text(subtitle, style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
              ]),
            ),
          ]),
          const SizedBox(height: 12),
          if (items.isEmpty)
            Text(emptyText, style: const TextStyle(fontSize: 11.5, color: AppColors.muted))
          else
            for (int i = 0; i < items.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: .14), shape: BoxShape.circle),
                    child: Text('${i + 1}',
                        style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.w700, color: color)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(items[i],
                        style: const TextStyle(
                            fontSize: 12.5, height: 1.5, color: AppColors.text)),
                  ),
                ]),
              ),
        ]),
      );
}

class _KnowledgeLink extends StatelessWidget {
  const _KnowledgeLink({required this.article});
  final KnowledgeArticle article;
  @override
  Widget build(BuildContext context) => GlassCard(
        padding: const EdgeInsets.all(16),
        tint: AppColors.primary,
        onTap: () => showKnowledgeSheet(context, article),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: .18),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.menu_book_rounded, color: AppColors.primary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('PELAJARI LEBIH LANJUT', style: AppText.label),
              const SizedBox(height: 3),
              Text(article.title, style: AppText.title),
            ]),
          ),
          const ArrowDot(),
        ]),
      );
}

class _PlantProbabilitySummary extends StatelessWidget {
  const _PlantProbabilitySummary({required this.health});
  final HealthSummary health;

  @override
  Widget build(BuildContext context) {
    final classes = health.classProbabilitySummary;
    if (classes.isEmpty) return const SizedBox.shrink();
    final healthy = classes.where((p) => p.isHealthy).fold<double>(
      0, (sum, p) => sum + p.confidence,
    );
    final diseases = classes.where((p) => !p.isHealthy).toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Ringkasan probabilitas seluruh daun', style: AppText.h2),
        const SizedBox(height: 5),
        Text('Rata-rata dari ${health.analyzedCount} daun yang berhasil dianalisis.',
          style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _ProbabilitySummaryMetric(
            title: 'Healthy Leaf rata-rata', value: healthy, color: AppColors.primary)),
          const SizedBox(width: 12),
          Expanded(child: _ProbabilitySummaryMetric(
            title: 'Total probabilitas penyakit', value: 1 - healthy, color: AppColors.chili)),
        ]),
        const Divider(color: Colors.white12, height: 24),
        const Text('Rata-rata per kelas', style: AppText.title),
        const SizedBox(height: 8),
        for (final p in classes)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(children: [
              Expanded(child: Text(p.displayName, style: const TextStyle(fontSize: 11))),
              Text('${(p.confidence * 100).toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          ),
        const SizedBox(height: 8),
        const Text(
          'Skor kesehatan adalah rata-rata probabilitas Healthy Leaf dari daun yang dianalisis; ini bukan persentase luas daun sehat atau diagnosis lapangan.',
          style: TextStyle(fontSize: 10.5, height: 1.4, color: AppColors.muted),
        ),
      ]),
    );
  }
}

class _ProbabilitySummaryMetric extends StatelessWidget {
  const _ProbabilitySummaryMetric({required this.title, required this.value, required this.color});
  final String title;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
      const SizedBox(height: 4),
      Text('${(value * 100).toStringAsFixed(1)}%',
        style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: color)),
      const SizedBox(height: 5),
      ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0), minHeight: 8,
        backgroundColor: Colors.white10, color: color,
      )),
    ],
  );
}

class _LeafDetails extends StatelessWidget {
  const _LeafDetails({required this.detections});
  final List<Detection> detections;

  @override
  Widget build(BuildContext context) {
    final leaves = detections.where((d) => d.disease != null).toList();
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Detail klasifikasi per daun', style: AppText.h2),
          const SizedBox(height: 6),
          const Text(
            'Probabilitas keluaran model untuk setiap crop daun. Bukan kepastian diagnosis.',
            style: TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < leaves.length; i++) ...[
            if (i > 0) const Divider(color: Colors.white12, height: 22),
            _LeafProbabilityRow(index: i + 1, disease: leaves[i].disease!),
          ],
        ],
      ),
    );
  }
}

class _LeafProbabilityRow extends StatelessWidget {
  const _LeafProbabilityRow({required this.index, required this.disease});
  final int index;
  final DiseaseInfo disease;

  @override
  Widget build(BuildContext context) {
    final probs = disease.probabilities;
    final healthy = probs.where((p) => p.isHealthy).fold<double>(
      0, (sum, p) => sum + p.confidence,
    );
    final diseaseClasses = probs.where((p) => !p.isHealthy).toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));
    final topDisease = diseaseClasses.isNotEmpty ? diseaseClasses.first : null;

    Widget metric(String label, double value, Color color) => Expanded(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10, color: AppColors.muted)),
        const SizedBox(height: 4),
        Text('${(value * 100).toStringAsFixed(1)}%',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 5),
        ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(
          value: value.clamp(0.0, 1.0), minHeight: 7,
          backgroundColor: Colors.white10, color: color,
        )),
      ]),
    );

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Daun $index', style: AppText.title),
      const SizedBox(height: 9),
      Row(children: [
        metric(topDisease?.displayName ?? 'Kelas penyakit', topDisease?.confidence ?? 0, AppColors.chili),
        const SizedBox(width: 14),
        metric('Healthy Leaf', healthy, AppColors.primary),
      ]),
      if (probs.isNotEmpty) ...[
        const SizedBox(height: 8),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsets.zero,
          title: const Text('Lihat semua probabilitas kelas',
            style: TextStyle(fontSize: 11, color: AppColors.muted)),
          children: [
            for (final p in probs)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  Expanded(child: Text(p.displayName, style: const TextStyle(fontSize: 11))),
                  Text('${(p.confidence * 100).toStringAsFixed(1)}%',
                    style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                ]),
              ),
          ],
        ),
      ],
    ]);
  }
}
