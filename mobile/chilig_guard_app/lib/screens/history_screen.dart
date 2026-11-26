import 'dart:io';

import 'package:flutter/material.dart';

import '../core/config/app_theme.dart';
import '../core/services/history_service.dart';
import '../widgets/glass.dart';
import 'result_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filter = 'Semua';

  Future<void> _confirmClear(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus semua riwayat?'),
        content: const Text('Semua hasil scan dan gambar yang tersimpan akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hapus semua')),
        ],
      ),
    );
    if (ok == true) await HistoryService.instance.clear();
  }

  bool _match(HistoryItem e) {
    final s = e.result.health.status;
    switch (_filter) {
      case 'Sehat':
        return s == 'healthy';
      case 'Perhatian':
        return s == 'warning' || s == 'critical';
      default:
        return true;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: ValueListenableBuilder<List<HistoryItem>>(
          valueListenable: HistoryService.instance.items,
          builder: (context, all, _) {
            final list = all.where(_match).toList();
            return ListView(
              padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 16, 18, 130),
              children: [
                Reveal(
                  child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    const Expanded(child: Text('Riwayat\nPemindaian', style: AppText.display)),
                    if (all.isNotEmpty)
                      Pressable(
                        onTap: () => _confirmClear(context),
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withValues(alpha: .09),
                            border: Border.all(color: Colors.white.withValues(alpha: .16)),
                          ),
                          child: const Icon(Icons.delete_sweep_outlined,
                              color: AppColors.text, size: 21),
                        ),
                      ),
                  ]),
                ),
                const SizedBox(height: 18),
                if (all.isEmpty)
                  const _EmptyHistory()
                else ...[
                  Reveal(
                    index: 1,
                    child: Row(children: [
                      for (final f in const ['Semua', 'Sehat', 'Perhatian']) ...[
                        Pressable(
                          onTap: () => setState(() => _filter = f),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                            decoration: BoxDecoration(
                              color: _filter == f
                                  ? AppColors.primary
                                  : Colors.white.withValues(alpha: .08),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                  color: _filter == f
                                      ? Colors.transparent
                                      : Colors.white.withValues(alpha: .16)),
                            ),
                            child: Text(f,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _filter == f ? AppColors.onAccent : AppColors.text,
                                )),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      const Spacer(),
                      Text('${list.length} item',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  if (list.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: Text('Tidak ada data pada filter ini.', style: AppText.body)),
                    ),
                  for (var i = 0; i < list.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Reveal(
                        index: i + 2,
                        child: Dismissible(
                          key: ValueKey(list[i].id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 22),
                            decoration: BoxDecoration(
                              color: AppColors.chili.withValues(alpha: .85),
                              borderRadius: BorderRadius.circular(26),
                            ),
                            child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                          ),
                          onDismissed: (_) => HistoryService.instance.remove(list[i].id),
                          child: HistoryTile(item: list[i]),
                        ),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      );
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 50),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  AppColors.primary.withValues(alpha: .25),
                  AppColors.primary.withValues(alpha: .04),
                ]),
                border: Border.all(color: AppColors.primary.withValues(alpha: .3)),
              ),
              child: const Icon(Icons.history_rounded, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            const Text('Belum ada riwayat scan', style: AppText.h2),
            const SizedBox(height: 8),
            const Text(
              'Hasil pemindaian tanaman yang kamu lakukan akan tersimpan di halaman ini.',
              textAlign: TextAlign.center,
              style: AppText.body,
            ),
          ]),
        ),
      );
}

class HistoryTile extends StatelessWidget {
  const HistoryTile({super.key, required this.item});
  final HistoryItem item;

  @override
  Widget build(BuildContext context) {
    final h = item.result.health;
    final color = AppColors.forStatus(h.status);
    final file = File(item.imagePath);
    final isUnknown = h.status == 'unknown' || h.score == null;
    final title = isUnknown
        ? 'Belum dianalisis'
        : (h.status == 'healthy'
            ? 'Sehat'
            : (h.primaryDisease?.displayName ?? h.statusLabel));
    return GlassCard(
      padding: const EdgeInsets.all(12),
      radius: 26,
      onTap: () => Navigator.push(
        context,
        appRoute(ResultScreen(imagePath: item.imagePath, result: item.result)),
      ),
      child: Row(children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            width: 74,
            height: 78,
            child: file.existsSync()
                ? Image.file(file, fit: BoxFit.cover, cacheWidth: 220)
                : Container(
                    color: Colors.white.withValues(alpha: .08),
                    child: const Icon(Icons.image_not_supported_outlined, color: AppColors.muted),
                  ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppText.title),
            const SizedBox(height: 5),
            Row(children: [
              const Icon(Icons.spa_outlined, size: 12, color: AppColors.muted),
              const SizedBox(width: 4),
              Expanded(
                child: Text('Fase ${item.result.growth.stage}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
              ),
            ]),
            const SizedBox(height: 3),
            Row(children: [
              const Icon(Icons.schedule_rounded, size: 12, color: AppColors.muted),
              const SizedBox(width: 4),
              Text(formatDateTime(item.createdAt),
                  style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            ]),
          ]),
        ),
        const SizedBox(width: 8),
        Container(
          constraints: const BoxConstraints(minWidth: 52),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: .14),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: color.withValues(alpha: .3)),
          ),
          child: Text(
            isUnknown ? '—' : '${h.score}%',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
          ),
        ),
      ]),
    );
  }
}
