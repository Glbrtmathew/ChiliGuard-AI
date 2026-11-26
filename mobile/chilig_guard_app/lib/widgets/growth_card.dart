import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import '../models/prediction_result.dart';
import 'glass.dart';

class GrowthCard extends StatelessWidget {
  const GrowthCard({super.key, required this.growth});
  final GrowthSummary? growth;

  static const _barColors = [AppColors.primary, AppColors.amber, AppColors.chili, AppColors.blue];

  @override
  Widget build(BuildContext context) {
    final g = growth;
    final entries = g?.counts.entries.toList() ?? [];
    entries.sort((a, b) => b.value.compareTo(a.value));
    final maxV = entries.isEmpty ? 1 : entries.first.value;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.primary.withValues(alpha: .3)),
            ),
            child: const Icon(Icons.spa_rounded, color: AppColors.primary, size: 21),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('PERTUMBUHAN', style: AppText.label),
              SizedBox(height: 3),
              Text('Fase tanaman', style: AppText.title),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${g?.totalObjects ?? 0}',
                style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w300,
                    letterSpacing: -1,
                    color: AppColors.primary)),
            const Text('objek', style: TextStyle(fontSize: 10, color: AppColors.muted)),
          ]),
        ]),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .06),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(children: [
            const Icon(Icons.eco_outlined, color: AppColors.primary, size: 18),
            const SizedBox(width: 8),
            const Text('Fase dominan', style: TextStyle(fontSize: 12, color: AppColors.muted)),
            const Spacer(),
            Flexible(
              child: Text(g?.stage ?? 'Belum ada data',
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
            ),
          ]),
        ),
        if (entries.isNotEmpty) ...[
          const SizedBox(height: 18),
          for (int i = 0; i < entries.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                SizedBox(
                  width: 92,
                  child: Text(entries[i].key,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.text, fontWeight: FontWeight.w500)),
                ),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: entries[i].value / maxV),
                    duration: Duration(milliseconds: 700 + i * 150),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, __) {
                      final c = _barColors[i % _barColors.length];
                      return Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: v.clamp(0.02, 1.0).toDouble(),
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              gradient: LinearGradient(
                                  colors: [c.withValues(alpha: .55), c]),
                              boxShadow: [
                                BoxShadow(color: c.withValues(alpha: .35), blurRadius: 8),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 20,
                  child: Text('${entries[i].value}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ]),
            ),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 14),
            child: Text('Belum ada objek pertumbuhan yang terdeteksi.', style: AppText.body),
          ),
      ]),
    );
  }
}
