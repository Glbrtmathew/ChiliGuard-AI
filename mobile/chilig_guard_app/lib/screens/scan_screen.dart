import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/config/app_config.dart';
import '../core/config/app_theme.dart';
import '../core/services/api_service.dart';
import '../core/services/history_service.dart';
import '../models/prediction_result.dart';
import '../widgets/detection_overlay.dart';
import '../widgets/glass.dart';
import 'result_screen.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.isActive});
  final bool isActive;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  CameraController? _controller;
  Timer? _timer;
  bool _liveOn = true;
  bool _busy = false; // sedang mengirim frame live
  bool _analyzing = false; // sedang analisis foto (capture/galeri)
  PredictionResult? _live;
  String? _error;
  int _fps10 = 0; // latensi terakhir (ms)

  // Animasi UI (garis pemindai, denyut tombol) — tidak mempengaruhi logika scan.
  late final AnimationController _anim =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2800))..repeat();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.isActive) _initCamera();
  }

  @override
  void didUpdateWidget(covariant ScanScreen old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive) {
      _initCamera();
    } else if (!widget.isActive && old.isActive) {
      _disposeCamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.isActive) return;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _disposeCamera();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller?.dispose();
    _anim.dispose();
    super.dispose();
  }

  Future<void> _initCamera() async {
    if (_controller != null) return;
    try {
      final cams = await availableCameras();
      if (cams.isEmpty) {
        if (mounted) setState(() => _error = 'Kamera tidak ditemukan.');
        return;
      }
      final back = cams.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cams.first,
      );
      final c = CameraController(
        back,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await c.initialize();
      try {
        await c.setFlashMode(FlashMode.off);
      } catch (_) {}
      if (!mounted || !widget.isActive) {
        await c.dispose();
        return;
      }
      setState(() {
        _controller = c;
        _error = null;
      });
      if (_liveOn) _startLive();
    } on CameraException catch (e) {
      if (mounted) {
        setState(() => _error = 'Kamera tidak dapat dibuka: ${e.description ?? e.code}');
      }
    }
  }

  Future<void> _disposeCamera() async {
    _timer?.cancel();
    _timer = null;
    final c = _controller;
    _controller = null;
    _live = null;
    if (mounted) setState(() {});
    await c?.dispose();
  }

  // ---------------- LIVE ----------------
  void _startLive() {
    _timer?.cancel();
    _timer = Timer.periodic(AppConfig.realtimeInterval, (_) => _liveTick());
  }

  void _stopLive() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _liveTick() async {
    final c = _controller;
    if (_busy || _analyzing || c == null || !c.value.isInitialized || c.value.isTakingPicture) {
      return;
    }
    _busy = true;
    File? tmp;
    try {
      final shot = await c.takePicture();
      tmp = File(shot.path);
      final r = await ApiService.instance.predict(tmp, realtime: true);
      if (mounted && _liveOn) {
        setState(() {
          _live = r;
          _fps10 = r.inferenceMs;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      // abaikan error frame tunggal
    } finally {
      _busy = false;
      try {
        if (tmp != null && tmp.existsSync()) tmp.deleteSync();
      } catch (_) {}
    }
  }

  void _toggleLive() {
    setState(() {
      _liveOn = !_liveOn;
      if (!_liveOn) _live = null;
    });
    _liveOn ? _startLive() : _stopLive();
  }

  // ---------------- CAPTURE / GALERI ----------------
  Future<void> _capture() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _analyzing) return;
    _stopLive();
    while (_busy) {
      await Future.delayed(const Duration(milliseconds: 80));
    }
    try {
      final shot = await c.takePicture();
      await _analyze(File(shot.path));
    } on CameraException catch (e) {
      _snack('Gagal mengambil foto: ${e.description ?? e.code}');
    } finally {
      if (mounted && _liveOn && widget.isActive) _startLive();
    }
  }

  Future<void> _pickGallery() async {
    if (_analyzing) return;
    final x = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 92);
    if (x == null) return;
    _stopLive();
    try {
      await _analyze(File(x.path));
    } finally {
      if (mounted && _liveOn && widget.isActive) _startLive();
    }
  }

  Future<void> _analyze(File file) async {
    if (!mounted) return;
    setState(() => _analyzing = true);
    try {
      final result = await ApiService.instance.predict(file);
      final item = await HistoryService.instance.saveScan(file, result);
      if (!mounted) return;
      await Navigator.push(
        context,
        appRoute(ResultScreen(imagePath: item.imagePath, result: item.result)),
      );
    } on ApiException catch (e) {
      _snack(e.message);
    } catch (e) {
      _snack('Terjadi kesalahan: $e');
    } finally {
      if (mounted) setState(() => _analyzing = false);
    }
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final ready = c != null && c.value.isInitialized;
    final media = MediaQuery.of(context);

    if (!widget.isActive) return const SizedBox.shrink();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: EdgeInsets.only(top: media.padding.top + 14),
            child: Column(
              children: [
                // header
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(children: [
                    const Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Pemindai', style: AppText.display),
                        SizedBox(height: 4),
                        Text('Arahkan kamera ke daun atau buah cabai', style: AppText.body),
                      ]),
                    ),
                    _StatusBadge(
                      on: _liveOn,
                      busy: _busy && _liveOn,
                      ms: (_live != null && _liveOn) ? _fps10 : null,
                    ),
                  ]),
                ),
                const SizedBox(height: 16),

                // viewfinder
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: ready ? 1 / c.value.aspectRatio : 3 / 4,
                        child: _Viewfinder(
                          anim: _anim,
                          scanning: _liveOn && ready,
                          hasLive: _live != null && _liveOn,
                          overlayBottom: [
                            if (_liveOn && _live != null) _LivePanel(result: _live!),
                            if (_error != null && ready)
                              Container(
                                margin: const EdgeInsets.only(top: 8),
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: AppColors.chili.withValues(alpha: .92),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(children: [
                                  const Icon(Icons.wifi_off_rounded,
                                      color: Colors.white, size: 16),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(_error!,
                                        style: const TextStyle(
                                            color: Colors.white, fontSize: 12)),
                                  ),
                                ]),
                              ),
                          ],
                          child: ready
                              ? Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    CameraPreview(c!),
                                    if (_live != null && _liveOn)
                                      DetectionOverlay(detections: _live!.detections),
                                  ],
                                )
                              : Center(
                                  child: _error != null
                                      ? Padding(
                                          padding: const EdgeInsets.all(32),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(Icons.videocam_off_rounded,
                                                  color: AppColors.muted, size: 36),
                                              const SizedBox(height: 12),
                                              Text(_error!,
                                                  textAlign: TextAlign.center,
                                                  style: AppText.body),
                                            ],
                                          ),
                                        )
                                      : const SizedBox(
                                          width: 30,
                                          height: 30,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2.4, color: AppColors.primary),
                                        ),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // dock kontrol
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: GlassCard(
                    radius: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _RoundBtn(icon: Icons.photo_library_rounded, onTap: _pickGallery),
                        _Shutter(anim: _anim, onTap: _capture),
                        _RoundBtn(
                          icon: _liveOn ? Icons.sensors_rounded : Icons.sensors_off_rounded,
                          active: _liveOn,
                          onTap: _toggleLive,
                        ),
                      ],
                    ),
                  ),
                ),
                // ruang untuk navigasi mengambang
                SizedBox(height: media.padding.bottom + 104),
              ],
            ),
          ),
          if (_analyzing) const Positioned.fill(child: _AnalyzingOverlay()),
        ],
      ),
    );
  }
}

// ───────────────────────── Komponen UI Scan ─────────────────────────

class _Viewfinder extends StatelessWidget {
  const _Viewfinder({
    required this.anim,
    required this.scanning,
    required this.hasLive,
    required this.child,
    required this.overlayBottom,
  });
  final Animation<double> anim;
  final bool scanning;
  final bool hasLive;
  final Widget child;
  final List<Widget> overlayBottom;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: Colors.white.withValues(alpha: .16), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: .10),
            blurRadius: 40,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(33),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: const Color(0xFF0A1A12)),
            child,
            IgnorePointer(
              child: AnimatedBuilder(
                animation: anim,
                builder: (_, __) => CustomPaint(
                  painter: _ScanFramePainter(
                    t: anim.value,
                    scanning: scanning,
                    dim: hasLive,
                  ),
                ),
              ),
            ),
            if (overlayBottom.isNotEmpty)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: Column(mainAxisSize: MainAxisSize.min, children: overlayBottom),
              ),
          ],
        ),
      ),
    );
  }
}

/// Sudut bracket bernafas + garis pemindai yang menyapu (tanpa teks).
class _ScanFramePainter extends CustomPainter {
  _ScanFramePainter({required this.t, required this.scanning, required this.dim});
  final double t;
  final bool scanning;
  final bool dim;

  @override
  void paint(Canvas canvas, Size size) {
    final breathe = (math.sin(t * math.pi * 2) + 1) / 2;
    final inset = 20.0 + breathe * 4;
    final len = 30.0;
    final r = Rect.fromLTRB(inset, inset, size.width - inset, size.height - inset);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..color = AppColors.primary.withValues(alpha: dim ? .55 : .95);

    Path corner(Offset o, double dx, double dy) => Path()
      ..moveTo(o.dx, o.dy + dy * len)
      ..lineTo(o.dx, o.dy + dy * 10)
      ..quadraticBezierTo(o.dx, o.dy, o.dx + dx * 10, o.dy)
      ..lineTo(o.dx + dx * len, o.dy);

    canvas.drawPath(corner(r.topLeft, 1, 1), p);
    canvas.drawPath(corner(r.topRight, -1, 1), p);
    canvas.drawPath(corner(r.bottomLeft, 1, -1), p);
    canvas.drawPath(corner(r.bottomRight, -1, -1), p);

    if (scanning && !dim) {
      // garis pemindai naik-turun dengan ekor gradien
      final k = (math.sin(t * math.pi * 2 - math.pi / 2) + 1) / 2;
      final y = r.top + 10 + k * (r.height - 20);
      final rect = Rect.fromLTRB(r.left + 6, y - 46, r.right - 6, y);
      canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.primary.withValues(alpha: 0),
              AppColors.primary.withValues(alpha: .20),
            ],
          ).createShader(rect),
      );
      canvas.drawLine(
        Offset(r.left + 6, y),
        Offset(r.right - 6, y),
        Paint()
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round
          ..color = AppColors.primary.withValues(alpha: .9)
          ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 2),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScanFramePainter old) =>
      old.t != t || old.scanning != scanning || old.dim != dim;
}

/// Lencana status kecil: titik berdenyut + latensi (tanpa kata "LIVE").
class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.on, required this.busy, required this.ms});
  final bool on;
  final bool busy;
  final int? ms;

  @override
  Widget build(BuildContext context) {
    final color = on ? AppColors.primary : AppColors.muted;
    return GlassPill(
      color: color,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: 14,
          height: 14,
          child: busy
              ? CircularProgressIndicator(strokeWidth: 2, color: color)
              : Icon(on ? Icons.sensors_rounded : Icons.sensors_off_rounded,
                  size: 15, color: color),
        ),
        if (ms != null) ...[
          const SizedBox(width: 7),
          Text('$ms ms',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
        ],
      ]),
    );
  }
}

class _RoundBtn extends StatelessWidget {
  const _RoundBtn({required this.icon, required this.onTap, this.active = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active
              ? AppColors.primary.withValues(alpha: .20)
              : Colors.white.withValues(alpha: .10),
          border: Border.all(
              color: active
                  ? AppColors.primary.withValues(alpha: .6)
                  : Colors.white.withValues(alpha: .16)),
        ),
        child: Icon(icon, color: active ? AppColors.primary : AppColors.text, size: 23),
      ),
    );
  }
}

class _Shutter extends StatelessWidget {
  const _Shutter({required this.anim, required this.onTap});
  final Animation<double> anim;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: .9,
      child: AnimatedBuilder(
        animation: anim,
        builder: (_, __) {
          final v = (math.sin(anim.value * math.pi * 2) + 1) / 2;
          return Container(
            width: 78,
            height: 78,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary.withValues(alpha: .55), width: 2),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: .18 + v * .22),
                  blurRadius: 18 + v * 14,
                ),
              ],
            ),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFE2FF6A), AppColors.primary, Color(0xFF8FD43A)],
                ),
              ),
              child: const Icon(Icons.center_focus_strong_rounded,
                  color: AppColors.onAccent, size: 32),
            ),
          );
        },
      ),
    );
  }
}

class _LivePanel extends StatelessWidget {
  const _LivePanel({required this.result});
  final PredictionResult result;

  @override
  Widget build(BuildContext context) {
    final h = result.health;
    final color = AppColors.forStatus(h.status);
    final d = h.primaryDisease;
    return GlassCard(
      radius: 24,
      padding: const EdgeInsets.all(14),
      tint: Colors.black,
      strength: 2.4,
      blur: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .18),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.favorite_rounded, color: color, size: 17),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                d == null
                    ? h.statusLabel
                    : '${d.displayName} (${(d.confidence * 100).toStringAsFixed(0)}%)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ),
            if (d != null)
              Text(h.statusLabel,
                  style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 11.5)),
          ]),
          const SizedBox(height: 10),
          Wrap(spacing: 6, runSpacing: 6, children: [
            _Tag(icon: Icons.eco_rounded, text: result.growth.stage),
            for (final e in result.growth.counts.entries)
              _Tag(icon: Icons.tag_rounded, text: '${e.key}: ${e.value}'),
          ]),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 12, color: AppColors.primary),
          const SizedBox(width: 5),
          Text(text,
              style: const TextStyle(
                  color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
        ]),
      );
}

/// Overlay saat analisis: blur + cincin pemindai berputar + pesan bergantian.
class _AnalyzingOverlay extends StatefulWidget {
  const _AnalyzingOverlay();
  @override
  State<_AnalyzingOverlay> createState() => _AnalyzingOverlayState();
}

class _AnalyzingOverlayState extends State<_AnalyzingOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  Timer? _t;
  int _i = 0;
  static const _msgs = [
    'Menganalisis tanaman…',
    'Mendeteksi daun & buah…',
    'Menilai kesehatan…',
    'Menyusun rekomendasi…',
  ];

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(milliseconds: 1800), (_) {
      if (mounted) setState(() => _i = (_i + 1) % _msgs.length);
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 350),
      builder: (_, v, child) => Opacity(opacity: v, child: child),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          color: AppColors.bg.withValues(alpha: .72),
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                width: 120,
                height: 120,
                child: AnimatedBuilder(
                  animation: _c,
                  builder: (_, __) => CustomPaint(painter: _RadarPainter(_c.value)),
                ),
              ),
              const SizedBox(height: 22),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 400),
                child: Text(
                  _msgs[_i],
                  key: ValueKey(_i),
                  style: const TextStyle(
                      color: AppColors.text, fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(height: 6),
              const Text('Mohon tunggu sebentar', style: AppText.body),
            ]),
          ),
        ),
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 4;
    for (var i = 0; i < 3; i++) {
      final k = (t + i / 3) % 1;
      canvas.drawCircle(
        c,
        r * (.35 + k * .65),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = AppColors.primary.withValues(alpha: (1 - k) * .5),
      );
    }
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(t * math.pi * 2);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = SweepGradient(
          colors: [
            AppColors.primary.withValues(alpha: 0),
            AppColors.primary.withValues(alpha: .55),
          ],
          stops: const [.55, 1],
        ).createShader(rect),
    );
    canvas.restore();
    canvas.drawCircle(c, 5, Paint()..color = AppColors.primary);
    canvas.drawCircle(
      c,
      10,
      Paint()..color = AppColors.primary.withValues(alpha: .25),
    );
  }

  @override
  bool shouldRepaint(covariant _RadarPainter old) => old.t != t;
}
