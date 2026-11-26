import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import '../core/data/chili_knowledge.dart';
import '../widgets/chili_art.dart';
import '../widgets/glass.dart';

/// Membuka detail artikel dalam bottom sheet kaca.
/// Dipakai dari Beranda, halaman Pengetahuan, dan halaman Hasil.
Future<void> showKnowledgeSheet(BuildContext context, KnowledgeArticle article) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .55),
    builder: (_) => _ArticleSheet(article: article),
  );
}

class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  String _cat = 'Semua';
  String _q = '';

  List<KnowledgeArticle> get _filtered => ChiliKnowledge.articles.where((a) {
        final okCat = _cat == 'Semua' || a.category == _cat;
        final q = _q.trim().toLowerCase();
        final okQ = q.isEmpty ||
            a.title.toLowerCase().contains(q) ||
            a.summary.toLowerCase().contains(q) ||
            a.subtitle.toLowerCase().contains(q);
        return okCat && okQ;
      }).toList();

  @override
  Widget build(BuildContext context) {
    final list = _filtered;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ListView(
        padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 16, 18, 130),
        children: [
          Reveal(
            child: Row(children: [
              const Expanded(
                child: Text('Pengetahuan\nCabai', style: AppText.display),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 84,
                height: 84,
                child: Stack(alignment: Alignment.center, children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [
                        AppColors.chili.withValues(alpha: .35),
                        AppColors.chili.withValues(alpha: 0),
                      ]),
                    ),
                  ),
                  const ChiliArt(size: 62, angle: -.3),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          Reveal(
            index: 1,
            child: TextField(
              onChanged: (v) => setState(() => _q = v),
              style: const TextStyle(color: AppColors.text),
              cursorColor: AppColors.primary,
              decoration: const InputDecoration(
                hintText: 'Cari penyakit, hama, nutrisi…',
                prefixIcon: Icon(Icons.search_rounded, color: AppColors.muted),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 2,
            child: SizedBox(
              height: 38,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: ChiliKnowledge.categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final c = ChiliKnowledge.categories[i];
                  final on = c == _cat;
                  return Pressable(
                    onTap: () => setState(() => _cat = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: on ? AppColors.primary : Colors.white.withValues(alpha: .08),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                            color: on ? Colors.transparent : Colors.white.withValues(alpha: .16)),
                      ),
                      child: Text(
                        c,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: on ? AppColors.onAccent : AppColors.text,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (_cat == 'Semua' && _q.trim().isEmpty) ...[
            const Reveal(index: 3, child: _ScovilleCard()),
            const SizedBox(height: 14),
            const Reveal(index: 4, child: _CycleCard()),
            const SizedBox(height: 26),
          ],
          SectionTitle(
            title: 'Artikel',
            subtitle: '${list.length} topik tersedia',
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: list.isEmpty
                ? const Padding(
                    key: ValueKey('empty'),
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text('Tidak ada artikel yang cocok.', style: AppText.body),
                    ),
                  )
                : Column(
                    key: ValueKey('$_cat|$_q'),
                    children: [
                      for (var i = 0; i < list.length; i++)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Reveal(index: i, child: ArticleTile(article: list[i])),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Kartu artikel (dipakai juga di Beranda).
class ArticleTile extends StatelessWidget {
  const ArticleTile({super.key, required this.article});
  final KnowledgeArticle article;

  @override
  Widget build(BuildContext context) {
    final a = article;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      radius: 26,
      onTap: () => showKnowledgeSheet(context, a),
      child: Row(children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [a.accent.withValues(alpha: .35), a.accent.withValues(alpha: .08)],
            ),
            border: Border.all(color: a.accent.withValues(alpha: .35)),
          ),
          child: Icon(a.icon, color: a.accent, size: 26),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(a.category.toUpperCase(),
                  style: TextStyle(
                      fontSize: 9.5,
                      letterSpacing: 1.1,
                      fontWeight: FontWeight.w700,
                      color: a.accent)),
              const SizedBox(width: 8),
              const Icon(Icons.schedule_rounded, size: 11, color: AppColors.muted),
              const SizedBox(width: 3),
              Text('${a.minutes} mnt',
                  style: const TextStyle(fontSize: 10, color: AppColors.muted)),
            ]),
            const SizedBox(height: 5),
            Text(a.title, style: AppText.title),
            const SizedBox(height: 2),
            Text(a.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
          ]),
        ),
        const SizedBox(width: 8),
        const ArrowDot(size: 28),
      ]),
    );
  }
}

// ───────────────────────── Skala Scoville ─────────────────────────

class _ScovilleCard extends StatelessWidget {
  const _ScovilleCard();

  @override
  Widget build(BuildContext context) {
    final lo = math.log(1000) / math.ln10;
    final hi = math.log(2000000) / math.ln10;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('TINGKAT KEPEDASAN', style: AppText.label),
        const SizedBox(height: 4),
        const Text('Skala Scoville', style: AppText.h2),
        const SizedBox(height: 4),
        const Text('Perkiraan umum; nilai nyata bervariasi antar varietas dan kondisi tanam.',
            style: AppText.body),
        const SizedBox(height: 18),
        for (var i = 0; i < ChiliKnowledge.scoville.length; i++) ...[
          _ScovilleRow(
            item: ChiliKnowledge.scoville[i],
            fraction: ((math.log(ChiliKnowledge.scoville[i].shu) / math.ln10 - lo) / (hi - lo))
                .clamp(0.05, 1.0)
                .toDouble(),
            delay: i * 120,
          ),
          if (i != ChiliKnowledge.scoville.length - 1) const SizedBox(height: 14),
        ],
      ]),
    );
  }
}

class _ScovilleRow extends StatelessWidget {
  const _ScovilleRow({required this.item, required this.fraction, required this.delay});
  final ScovilleItem item;
  final double fraction;
  final int delay;

  @override
  Widget build(BuildContext context) {
    final color = Color.lerp(AppColors.primary, AppColors.chili, fraction)!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
          child: Text(item.name,
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        ),
        Text(item.range, style: const TextStyle(fontSize: 10.5, color: AppColors.muted)),
      ]),
      const SizedBox(height: 7),
      TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: fraction),
        duration: Duration(milliseconds: 900 + delay),
        curve: Curves.easeOutCubic,
        builder: (_, v, __) => Container(
          height: 9,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: v,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                gradient: LinearGradient(colors: [
                  AppColors.primary,
                  AppColors.amber,
                  color,
                ]),
                boxShadow: [BoxShadow(color: color.withValues(alpha: .4), blurRadius: 8)],
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

// ───────────────────────── Siklus tanam ─────────────────────────

class _CycleCard extends StatelessWidget {
  const _CycleCard();

  @override
  Widget build(BuildContext context) {
    const steps = ChiliKnowledge.cycle;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('KALENDER TANAM', style: AppText.label),
        const SizedBox(height: 4),
        const Text('Siklus hidup cabai', style: AppText.h2),
        const SizedBox(height: 4),
        const Text('HSS = hari setelah semai, HST = hari setelah tanam (perkiraan).',
            style: AppText.body),
        const SizedBox(height: 18),
        for (var i = 0; i < steps.length; i++)
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SizedBox(
                width: 38,
                child: Column(children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary.withValues(alpha: .14),
                      border: Border.all(color: AppColors.primary.withValues(alpha: .4)),
                    ),
                    child: Icon(steps[i].icon, size: 17, color: AppColors.primary),
                  ),
                  if (i != steps.length - 1)
                    Expanded(
                      child: Container(
                        width: 1.5,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.primary.withValues(alpha: .5),
                              AppColors.primary.withValues(alpha: .05),
                            ],
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: i == steps.length - 1 ? 0 : 18),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: Text(steps[i].title, style: AppText.title)),
                      Text(steps[i].when,
                          style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.primary,
                              fontWeight: FontWeight.w600)),
                    ]),
                    const SizedBox(height: 3),
                    Text(steps[i].desc, style: AppText.body),
                  ]),
                ),
              ),
            ]),
          ),
      ]),
    );
  }
}

// ───────────────────────── Detail artikel ─────────────────────────

class _ArticleSheet extends StatelessWidget {
  const _ArticleSheet({required this.article});
  final KnowledgeArticle article;

  @override
  Widget build(BuildContext context) {
    final a = article;
    return DraggableScrollableSheet(
      initialChildSize: .88,
      minChildSize: .5,
      maxChildSize: .95,
      expand: false,
      builder: (context, controller) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF16352A).withValues(alpha: .94),
                  const Color(0xFF08170F).withValues(alpha: .98),
                ],
              ),
              border: Border(top: BorderSide(color: Colors.white.withValues(alpha: .18))),
            ),
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 40),
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: .25),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                Row(children: [
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [a.accent.withValues(alpha: .4), a.accent.withValues(alpha: .1)],
                      ),
                      border: Border.all(color: a.accent.withValues(alpha: .4)),
                    ),
                    child: Icon(a.icon, color: a.accent, size: 30),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(a.category.toUpperCase(),
                          style: TextStyle(
                              fontSize: 10,
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w700,
                              color: a.accent)),
                      const SizedBox(height: 4),
                      Text('Baca ${a.minutes} menit', style: AppText.body),
                    ]),
                  ),
                ]),
                const SizedBox(height: 18),
                Text(a.title, style: AppText.display.copyWith(fontSize: 30)),
                const SizedBox(height: 12),
                Text(a.summary,
                    style: const TextStyle(fontSize: 14, height: 1.6, color: AppColors.text)),
                const SizedBox(height: 20),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  for (final e in a.facts.entries)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .07),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white.withValues(alpha: .12)),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(e.key.toUpperCase(),
                            style: const TextStyle(
                                fontSize: 9, letterSpacing: 1, color: AppColors.muted)),
                        const SizedBox(height: 4),
                        Text(e.value,
                            style: TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700, color: a.accent)),
                      ]),
                    ),
                ]),
                for (final s in a.sections) ...[
                  const SizedBox(height: 26),
                  Text(s.heading, style: AppText.h2),
                  const SizedBox(height: 12),
                  for (var i = 0; i < s.points.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 11),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                          width: 22,
                          height: 22,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: a.accent.withValues(alpha: .15),
                          ),
                          child: Text('${i + 1}',
                              style: TextStyle(
                                  fontSize: 10.5, fontWeight: FontWeight.w700, color: a.accent)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(s.points[i],
                              style: const TextStyle(
                                  fontSize: 13, height: 1.55, color: AppColors.text)),
                        ),
                      ]),
                    ),
                ],
                const SizedBox(height: 18),
                const Text(
                  'Informasi bersifat edukatif. Dosis dan bahan aktif pestisida/pupuk mengikuti label produk dan anjuran penyuluh pertanian setempat.',
                  style: TextStyle(fontSize: 10.5, height: 1.5, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
