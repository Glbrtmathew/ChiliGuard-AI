import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/config/app_config.dart';
import 'core/config/app_theme.dart';
import 'core/services/api_service.dart';
import 'core/services/history_service.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
import 'screens/knowledge_screen.dart';
import 'screens/scan_screen.dart';
import 'widgets/app_backdrop.dart';
import 'widgets/glass.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.instance.init();
  await HistoryService.instance.load();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  runApp(const ChiliGuardApp());
}

class ChiliGuardApp extends StatelessWidget {
  const ChiliGuardApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: AppConfig.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const MainShell(),
      );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bg,
        extendBody: true,
        body: Stack(children: [
          // latar daun animasi satu kali untuk semua tab
          Positioned.fill(
            child: AppBackdrop(
              child: IndexedStack(index: _index, children: [
                HomeScreen(
                  onScan: () => _go(1),
                  onHistory: () => _go(3),
                  onKnowledge: () => _go(2),
                ),
                ScanScreen(isActive: _index == 1),
                const KnowledgeScreen(),
                const HistoryScreen(),
              ]),
            ),
          ),
          Positioned(
            left: 18,
            right: 18,
            bottom: MediaQuery.of(context).padding.bottom + 14,
            child: _GlassNavBar(index: _index, onChanged: _go),
          ),
        ]),
      );
}

class _NavItem {
  const _NavItem(this.icon, this.activeIcon, this.label);
  final IconData icon, activeIcon;
  final String label;
}

class _GlassNavBar extends StatelessWidget {
  const _GlassNavBar({required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  static const _items = [
    _NavItem(Icons.grid_view_outlined, Icons.grid_view_rounded, 'Beranda'),
    _NavItem(Icons.center_focus_weak_outlined, Icons.center_focus_strong_rounded, 'Scan'),
    _NavItem(Icons.menu_book_outlined, Icons.menu_book_rounded, 'Pengetahuan'),
    _NavItem(Icons.history_outlined, Icons.history_rounded, 'Riwayat'),
  ];

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 36,
      blur: 26,
      strength: 1.5,
      padding: const EdgeInsets.all(8),
      child: Row(children: [
        for (var i = 0; i < _items.length; i++)
          Expanded(
            flex: i == index ? 3 : 1,
            child: Pressable(
              onTap: () => onChanged(i),
              scale: .94,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                height: 50,
                decoration: BoxDecoration(
                  color: i == index ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: i == index
                      ? [BoxShadow(color: AppColors.primary.withValues(alpha: .35), blurRadius: 16)]
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      i == index ? _items[i].activeIcon : _items[i].icon,
                      size: 22,
                      color: i == index ? AppColors.onAccent : AppColors.muted,
                    ),
                    if (i == index)
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 7),
                          child: Text(
                            _items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.clip,
                            softWrap: false,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.onAccent,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
      ]),
    );
  }
}
