import 'dart:async';

import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/config/app_theme.dart';
import '../core/data/chili_knowledge.dart';
import '../core/services/api_service.dart';
import '../core/services/history_service.dart';
import '../widgets/chili_art.dart';
import '../widgets/glass.dart';
import '../widgets/growth_card.dart';
import '../widgets/growth_journey_3d.dart';
import '../widgets/health_card.dart';
import '../widgets/trend_chart.dart';
import 'history_screen.dart';
import 'knowledge_screen.dart';
import '../widgets/growth_bar_chart.dart';
import '../widgets/leaf_health_donut_chart.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.onScan,
    required this.onHistory,
    this.onKnowledge,
  });
  final VoidCallback onScan;
  final VoidCallback onHistory;

  /// Opsional: pindah ke tab Pengetahuan. Bila null, membuka halaman terpisah.
  final VoidCallback? onKnowledge;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  ServerStatus? _status;
  bool _checking = false;
  int _factIndex = 0;
  Timer? _factTimer;

  @override
void initState() {
  super.initState();

  unawaited(HistoryService.instance.load());

  _check();

  _factTimer = Timer.periodic(const Duration(seconds: 7), (_) {
    if (mounted) {
      setState(() {
        _factIndex =
            (_factIndex + 1) % ChiliKnowledge.facts.length;
      });
    }
  });
}

  @override
  void dispose() {
    _factTimer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (mounted) setState(() => _checking = true);
    final s = await ApiService.instance.checkHealth();
    if (!mounted) return;
    setState(() {
      _status = s;
      _checking = false;
    });
  }

  Future<void> _editServer() async {
    final ctrl = TextEditingController(text: ApiService.instance.baseUrl);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Pengaturan server'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              keyboardType: TextInputType.url,
              style: const TextStyle(color: AppColors.text),
              decoration: const InputDecoration(
                  labelText: 'Alamat API', hintText: 'http://192.168.1.10:8000'),
            ),
            const SizedBox(height: 12),
            const Text('HP fisik dan laptop harus terhubung ke jaringan Wi-Fi yang sama.',
                style: TextStyle(fontSize: 12, color: AppColors.muted)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Simpan')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await ApiService.instance.setBaseUrl(ctrl.text);
        await _check();
      } on ApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
        }
      }
    }
    ctrl.dispose();
  }

  void _openKnowledge() {
    if (widget.onKnowledge != null) {
      widget.onKnowledge!();
    } else {
      Navigator.push(context, appRoute(const KnowledgeScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return RefreshIndicator(
      onRefresh: _check,
      color: AppColors.onAccent,
      backgroundColor: AppColors.primary,
      edgeOffset: top + 10,
      child: ValueListenableBuilder<List<HistoryItem>>(
        valueListenable: HistoryService.instance.items,
        builder: (context, list, _) {
          final total = list.length;
          final healthy = list.where((e) => e.result.health.status == 'healthy').length;
          final issues = list
              .where((e) => ['warning', 'critical'].contains(e.result.health.status))
              .length;
          final latest = list.isEmpty ? null : list.first;

          // data tren: skor kesehatan terakhir (maks 7), urut lama → baru
          // Ambil maksimal 7 hasil scan terbaru yang memiliki skor.
          final scored = list
          .where((e) => e.result.health.score != null)
          .take(7)
          .toList()
          .reversed
          .toList();
          final trendValues = [
            for (final e in scored)
              e.result.health.score!.toDouble(),
          ];

          final trendLabels = [
            for (final e in scored)
              '${e.createdAt.day.toString().padLeft(2, '0')}/'
              '${e.createdAt.month.toString().padLeft(2, '0')}',
          ];

          // Rekap distribusi fase dari seluruh riwayat scan.
          final growthTotals = <String, int>{
            'Seedling': 0,
            'Vegetative': 0,
            'Flowering': 0,
            'Fruiting': 0,
          };
          for (final item in list) {
            for (final entry in item.result.growth.counts.entries) {
              final key = growthTotals.keys.firstWhere(
                (stage) => stage.toLowerCase() == entry.key.toLowerCase(),
                orElse: () => '',
              );
              if (key.isNotEmpty) {
                growthTotals[key] = growthTotals[key]! + entry.value;
              }
            }
          }
          final latestHealth = latest?.result.health;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(18, top + 14, 18, 130),
            children: [
              Reveal(
                child: _TopBar(
                  status: _status,
                  checking: _checking,
                  onServerTap: _editServer,
                ),
              ),
              const SizedBox(height: 26),
              const Reveal(
                index: 1,
                child: Text('Pusat Pemantauan\nCabai', style: AppText.display),
              ),
              const SizedBox(height: 22),

              // dua kartu aksi utama
              Reveal(
                index: 2,
                child: SizedBox(
                  height: 236,
                  child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Expanded(
                      child: _FeatureCard(
                        title: 'Scan\nTanaman',
                        badge: _scanBadge(),
                        action: 'Mulai scan',
                        art: const SproutArt(size: 96),
                        glow: AppColors.primary,
                        onTap: widget.onScan,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _FeatureCard(
                        title: 'Pengetahuan\nCabai',
                        badge: '${ChiliKnowledge.articles.length} artikel',
                        action: 'Pelajari',
                        art: const ChiliArt(size: 84, angle: -.25),
                        glow: AppColors.chili,
                        onTap: _openKnowledge,
                      ),
                    ),
                  ]),
                ),
              ),
              const SizedBox(height: 24),

              // statistik (gaya "112h / 1h / +25%")
              Reveal(
                index: 3,
                child: GlassCard(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 20),
                  child: Row(children: [
                    _Stat(value: total, label: 'Total scan'),
                    const _VDivider(),
                    _Stat(value: healthy, label: 'Sehat', color: AppColors.primary),
                    const _VDivider(),
                    _Stat(value: issues, label: 'Perhatian', color: AppColors.amber),
                  ]),
                ),
              ),
              const SizedBox(height: 14),

              Reveal(index: 4, child: _FactCard(index: _factIndex, onTap: _openKnowledge)),
              const SizedBox(height: 30),

              Reveal(
                index: 5,
                child: SectionTitle(
                  title: 'Ringkasan terakhir',
                  subtitle: latest == null
                      ? 'Hasil analisis akan muncul di sini'
                      : 'Pembaruan dari pemindaian terbaru',
                ),
              ),
              const SizedBox(height: 14),
              HealthCard(health: latest?.result.health),
              const SizedBox(height: 12),
              HealthTrendChart(values: trendValues, labels: trendLabels),
              const SizedBox(height: 12),
              LeafHealthDonutChart(
                healthy: latestHealth?.healthyCount ?? 0,
                affected: latestHealth?.affectedCount ?? 0,
                uncertain: latestHealth?.uncertainCount ?? 0,
              ),
              const SizedBox(height: 12),
              GrowthBarChart(data: growthTotals),
              const SizedBox(height: 12),
              GrowthJourney3D(growth: latest?.result.growth),
              const SizedBox(height: 12),
              GrowthCard(growth: latest?.result.growth),
              const SizedBox(height: 30),

              // pengetahuan (carousel)
              SectionTitle(
                title: 'Pengetahuan untuk petani',
                subtitle: 'Budidaya, penyakit, hama & panen',
                trailing: TextButton(
                  onPressed: _openKnowledge,
                  child: const Text('Lihat semua'),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 168,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: ChiliKnowledge.articles.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => _KnowledgeMini(article: ChiliKnowledge.articles[i]),
                ),
              ),
              const SizedBox(height: 30),

              SectionTitle(
                title: 'Aktivitas terbaru',
                subtitle: 'Riwayat pemindaian tanaman',
                trailing: list.isNotEmpty
                    ? TextButton(onPressed: widget.onHistory, child: const Text('Lihat semua'))
                    : null,
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                GlassCard(
                  padding: const EdgeInsets.all(26),
                  child: const SizedBox(
                    width: double.infinity,
                    child: Column(children: [
                      Icon(Icons.photo_camera_back_outlined, size: 34, color: AppColors.muted),
                      SizedBox(height: 10),
                      Text('Belum ada aktivitas scan', style: AppText.title),
                      SizedBox(height: 4),
                      Text('Hasil pemindaian akan tersimpan di sini.',
                          textAlign: TextAlign.center, style: AppText.body),
                    ]),
                  ),
                )
              else
                for (final item in list.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: HistoryTile(item: item),
                  ),
            ],
          );
        },
      ),
    );
  }

  String _scanBadge() {
    if (_checking) return 'Memeriksa…';
    final online = _status?.online == true;
    final ready = online && _status?.modelsLoaded == true;
    if (ready) return 'AI siap';
    if (online) return 'Model belum lengkap';
    return 'Server offline';
  }
}

// ───────────────────────── Bagian-bagian Beranda ─────────────────────────

class _TopBar extends StatelessWidget {
  const _TopBar({required this.status, required this.checking, required this.onServerTap});
  final ServerStatus? status;
  final bool checking;
  final VoidCallback onServerTap;

  @override
  Widget build(BuildContext context) {
    final online = status?.online == true;
    final ready = online && status?.modelsLoaded == true;
    final dot = checking
        ? AppColors.muted
        : ready
            ? AppColors.primary
            : online
                ? AppColors.amber
                : AppColors.chili;
    final text = checking
        ? 'Memeriksa server'
        : ready
            ? 'AI Engine aktif'
            : online
                ? 'Model belum lengkap'
                : 'Server offline';

    return Row(children: [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primary, Color(0xFF6FD04A)],
          ),
          boxShadow: [
            BoxShadow(color: AppColors.primary.withValues(alpha: .35), blurRadius: 18),
          ],
        ),
        child: const Icon(Icons.spa_rounded, color: AppColors.onAccent, size: 24),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text(AppConfig.appName,
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -.3,
                  color: AppColors.text)),
          const SizedBox(height: 2),
          Row(children: [
            _PulseDot(color: dot, pulse: !checking && ready),
            const SizedBox(width: 6),
            Flexible(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ),
          ]),
        ]),
      ),
      Pressable(
        onTap: onServerTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: .09),
            border: Border.all(color: Colors.white.withValues(alpha: .16)),
          ),
          child: const Icon(Icons.tune_rounded, color: AppColors.text, size: 21),
        ),
      ),
    ]);
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.color, required this.pulse});
  final Color color;
  final bool pulse;
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 14,
        height: 14,
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Stack(alignment: Alignment.center, children: [
            if (widget.pulse)
              Container(
                width: 14 * (.4 + _c.value * .6),
                height: 14 * (.4 + _c.value * .6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: .35 * (1 - _c.value)),
                ),
              ),
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
            ),
          ]),
        ),
      );
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.title,
    required this.badge,
    required this.action,
    required this.art,
    required this.glow,
    required this.onTap,
  });
  final String title, badge, action;
  final Widget art;
  final Color glow;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassCard(
        padding: EdgeInsets.zero,
        radius: 30,
        onTap: onTap,
        child: Stack(children: [
          Positioned(
            right: -22,
            top: -22,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  glow.withValues(alpha: .32),
                  glow.withValues(alpha: 0),
                ]),
              ),
            ),
          ),
          Positioned(right: 6, top: 8, child: _Floating(child: art)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 70),
              Text(title, style: AppText.h2.copyWith(height: 1.15)),
              const SizedBox(height: 10),
              GlassPill(
                color: glow,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Text(badge,
                    style: TextStyle(
                        fontSize: 10.5, fontWeight: FontWeight.w700, color: glow)),
              ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                  child: Text(action,
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
                const ArrowDot(),
              ]),
            ]),
          ),
        ]),
      );
}

/// Melayang naik-turun pelan.
class _Floating extends StatefulWidget {
  const _Floating({required this.child});
  final Widget child;
  @override
  State<_Floating> createState() => _FloatingState();
}

class _FloatingState extends State<_Floating> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, child) {
          final v = Curves.easeInOut.transform(_c.value);
          return Transform.translate(
            offset: Offset(0, -6 + v * 12),
            child: Transform.rotate(angle: (v - .5) * .08, child: child),
          );
        },
        child: widget.child,
      );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, this.color});
  final int value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value.toDouble()),
            duration: const Duration(milliseconds: 1000),
            curve: Curves.easeOutCubic,
            builder: (_, v, __) => Text(
              '${v.round()}',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w300,
                letterSpacing: -1,
                color: color ?? AppColors.text,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        ]),
      );
}

class _VDivider extends StatelessWidget {
  const _VDivider();
  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: 36, color: Colors.white.withValues(alpha: .12));
}

class _FactCard extends StatelessWidget {
  const _FactCard({required this.index, required this.onTap});
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final f = ChiliKnowledge.facts[index % ChiliKnowledge.facts.length];
    return GlassCard(
      padding: const EdgeInsets.all(18),
      tint: AppColors.primary,
      onTap: onTap,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: .2),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.lightbulb_rounded, color: AppColors.primary, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, .2), end: Offset.zero).animate(anim),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey(index),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('TAHUKAH KAMU?', style: AppText.label),
                const SizedBox(height: 5),
                Text(f.title, style: AppText.title),
                const SizedBox(height: 4),
                Text(f.body, style: const TextStyle(fontSize: 12, height: 1.5, color: AppColors.muted)),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

class _KnowledgeMini extends StatelessWidget {
  const _KnowledgeMini({required this.article});
  final KnowledgeArticle article;

  @override
  Widget build(BuildContext context) {
    final a = article;
    return SizedBox(
      width: 168,
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        radius: 28,
        onTap: () => showKnowledgeSheet(context, a),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(15),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [a.accent.withValues(alpha: .4), a.accent.withValues(alpha: .08)],
              ),
              border: Border.all(color: a.accent.withValues(alpha: .35)),
            ),
            child: Icon(a.icon, color: a.accent, size: 22),
          ),
          const Spacer(),
          Text(a.category.toUpperCase(),
              style: TextStyle(
                  fontSize: 9,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                  color: a.accent)),
          const SizedBox(height: 4),
          Text(a.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13.5, fontWeight: FontWeight.w600, height: 1.2, color: AppColors.text)),
        ]),
      ),
    );
  }
}
