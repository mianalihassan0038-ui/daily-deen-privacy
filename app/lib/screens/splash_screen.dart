import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../core/theme.dart';
import '../services/quran_repo.dart';

/// Opening screen: the Daily Deen logo, a "D" made of emerald tasbeeh beads,
/// builds itself bead by bead, then the imam bead, tassel and crescent
/// appear, and finally the name.
/// How long the opening screen stays (the logo builds in the first ~1.7 s,
/// the loading bar runs for the whole time).
const splashDuration = Duration(seconds: 2);

/// Fraction of [splashDuration] used by the logo animation.
const _logoPart = 0.85;

class SplashScreen extends StatefulWidget {
  final VoidCallback onDone;
  const SplashScreen({super.key, required this.onDone});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: splashDuration)
    ..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Warm up the Quran index while the splash is visible.
    QuranRepository.instance.ensureLoaded().catchError((_) {});
    _timer = Timer(splashDuration + const Duration(milliseconds: 150), widget.onDone);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final s = state.s;
    final urdu = state.settings.urdu;
    final title = CurvedAnimation(parent: _c, curve: const Interval(0.62 * _logoPart, 0.9 * _logoPart, curve: Curves.easeOutCubic));
    final tag = CurvedAnimation(parent: _c, curve: const Interval(0.75 * _logoPart, _logoPart, curve: Curves.easeOut));
    final size = MediaQuery.sizeOf(context);
    final logo = math.min(230.0, size.width * 0.56);

    return Scaffold(
      backgroundColor: AppColors.cream,
      body: Stack(
        children: [
          // Soft gold light behind the logo.
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(0, -0.22),
                  radius: 0.8,
                  colors: [Color(0xFFFFF1CC), Color(0xFFFAF6EE), Color(0xFFEFE7D6)],
                  stops: [0, 0.55, 1],
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 110,
            child: FadeTransition(
              opacity: CurvedAnimation(parent: _c, curve: const Interval(0.3 * _logoPart, 0.8 * _logoPart)),
              child: const CustomPaint(painter: _SkylinePainter()),
            ),
          ),
          // Credit line at the very bottom of the screen.
          Positioned(
            left: 0,
            right: 0,
            bottom: 18,
            child: SafeArea(
              top: false,
              child: FadeTransition(
                opacity: tag,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.gold.withValues(alpha: 0.5)),
                    ),
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(text: urdu ? 'تیار کردہ: ' : 'Made by '),
                        const TextSpan(
                            text: 'Ali Hassan', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.emerald)),
                      ]),
                      key: const Key('splash_credit'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13.5, color: AppColors.ink, letterSpacing: 0.3),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    key: const Key('splash_logo'),
                    width: logo,
                    height: logo,
                    child: AnimatedBuilder(
                      animation: _c,
                      builder: (_, __) => CustomPaint(painter: TasbeehLogoPainter(progress: (_c.value / _logoPart).clamp(0.0, 1.0))),
                    ),
                  ),
                  const SizedBox(height: 18),
                  FadeTransition(
                    opacity: title,
                    child: SlideTransition(
                      position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(title),
                      child: Text(
                        s.t('app_name'),
                        style: urdu
                            ? const TextStyle(fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.emerald)
                            : displayStyle(size: 40, color: AppColors.emerald),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  FadeTransition(
                    opacity: tag,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        s.t('splash_tagline'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.mutedInk, fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  FadeTransition(
                    opacity: tag,
                    child: SizedBox(
                      width: 120,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: AnimatedBuilder(
                          animation: _c,
                          builder: (_, __) => LinearProgressIndicator(
                            value: _c.value,
                            minHeight: 5,
                            color: AppColors.gold,
                            backgroundColor: AppColors.gold.withValues(alpha: 0.18),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Daily Deen mark: a "D" of emerald tasbeeh beads with a gold imam
/// bead, tassel and crescent. [progress] 0→1 builds it; 1 is the full logo.
class TasbeehLogoPainter extends CustomPainter {
  final double progress;
  const TasbeehLogoPainter({this.progress = 1});

  static List<Offset> beads() {
    const x0 = 72.0;
    final list = <Offset>[for (var i = 0; i < 8; i++) Offset(x0, 44 + i * 16.0)];
    // Straight side top→bottom, then the curve top→bottom.
    final curve = <Offset>[];
    for (var i = 1; i < 11; i++) {
      final a = (-90 + 180 * i / 11) * math.pi / 180;
      curve.add(Offset(x0 + 4 + 56 * math.cos(a), 100 + 56 * math.sin(a)));
    }
    return [...list, ...curve];
  }

  double _seg(double start, double len) => ((progress - start) / len).clamp(0.0, 1.0);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / 200;
    canvas.save();
    canvas.scale(k);
    final b = beads();
    // Bead order: straight side top→bottom, then the curve bottom→top.
    final order = [...b.take(8).toList().reversed, ...b.skip(8)];
    const gold = [Color(0xFFFFF0BE), Color(0xFFF3D27E), Color(0xFFB8841F)];

    // Thread.
    final thread = Paint()
      ..color = const Color(0xFFC9962E).withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final tp = Path()..moveTo(order.first.dx, order.first.dy);
    final shown = (order.length * _seg(0.02, 0.5)).floor();
    for (var i = 1; i < shown && i < order.length; i++) {
      tp.lineTo(order[i].dx, order[i].dy);
    }
    canvas.drawPath(tp, thread);

    for (var i = 0; i < order.length; i++) {
      final t = Curves.easeOutBack.transform(_seg(0.02 + i * 0.027, 0.14));
      if (t <= 0) continue;
      final c = order[i];
      final r = 8.0 * t;
      canvas.drawCircle(
          c + const Offset(0, 3),
          r,
          Paint()
            ..color = const Color(0x55064E36)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));
      canvas.drawCircle(
          c,
          r,
          Paint()
            ..shader = const RadialGradient(
              center: Alignment(-0.3, -0.45),
              radius: 0.9,
              colors: [Color(0xFF3DDC9E), Color(0xFF12A070), Color(0xFF0A6646), Color(0xFF043D2A)],
              stops: [0, 0.35, 0.75, 1],
            ).createShader(Rect.fromCircle(center: c, radius: math.max(r, 0.1))));
      canvas.drawCircle(c + Offset(-2.5 * t, -3 * t), 2.6 * t, Paint()..color = Colors.white.withValues(alpha: 0.75));
    }

    // Imam bead and tassel.
    final it = _seg(0.55, 0.15);
    if (it > 0) {
      final o = Paint()..color = Colors.white.withValues(alpha: it);
      final goldPaint = Paint()
        ..shader = const LinearGradient(colors: gold, begin: Alignment.topCenter, end: Alignment.bottomCenter)
            .createShader(const Rect.fromLTWH(40, 150, 40, 50));
      canvas.saveLayer(const Rect.fromLTWH(0, 0, 200, 200), o);
      canvas.drawLine(const Offset(72, 160), const Offset(60, 172), goldPaint..strokeWidth = 3);
      canvas.drawOval(Rect.fromCenter(center: const Offset(56, 177), width: 14, height: 18), goldPaint);
      final tassel = Paint()
        ..shader = goldPaint.shader
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      final len = 13 * Curves.easeOut.transform(it);
      canvas.drawLine(const Offset(50, 184), Offset(50 - 3 * len / 13, 184 + len), tassel);
      canvas.drawLine(const Offset(56, 186), Offset(56, 186 + len), tassel);
      canvas.drawLine(const Offset(62, 184), Offset(62 + 3 * len / 13, 184 + len), tassel);
      canvas.restore();
    }

    // Crescent, with a soft glow.
    final ct = Curves.easeOutBack.transform(_seg(0.62, 0.22));
    if (ct > 0) {
      const center = Offset(106, 100);
      canvas.drawCircle(
          center,
          40 * ct,
          Paint()
            ..shader = RadialGradient(colors: [const Color(0xFFFFE08A).withValues(alpha: 0.5), const Color(0x00FFE08A)])
                .createShader(Rect.fromCircle(center: center, radius: 40)));
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(ct);
      canvas.rotate((1 - ct) * -0.6);
      final moon = Path.combine(
        PathOperation.difference,
        Path()..addOval(Rect.fromCircle(center: Offset.zero, radius: 22)),
        Path()..addOval(Rect.fromCircle(center: const Offset(9, -5), radius: 18)),
      );
      canvas.drawShadow(moon, const Color(0xFF3A2600), 3, false);
      canvas.drawPath(
          moon,
          Paint()
            ..shader = const LinearGradient(colors: gold, begin: Alignment.topCenter, end: Alignment.bottomCenter)
                .createShader(const Rect.fromLTWH(-22, -22, 44, 44)));
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TasbeehLogoPainter old) => old.progress != progress;
}

/// Faint emerald mosque skyline at the bottom of the splash.
class _SkylinePainter extends CustomPainter {
  const _SkylinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = AppColors.emerald.withValues(alpha: 0.10);
    final w = size.width, b = size.height, h = size.height;
    void dome(double cx, double r, double base) {
      canvas.drawRect(Rect.fromLTWH(cx - r, b - base, r * 2, base), p);
      canvas.drawArc(Rect.fromCircle(center: Offset(cx, b - base), radius: r), math.pi, math.pi, true, p);
    }

    void minaret(double cx, double mh) {
      canvas.drawRect(Rect.fromLTWH(cx - 4, b - mh, 8, mh), p);
      canvas.drawPath(
          Path()
            ..moveTo(cx - 6, b - mh)
            ..lineTo(cx, b - mh - 14)
            ..lineTo(cx + 6, b - mh)
            ..close(),
          p);
    }

    dome(w * 0.16, h * 0.2, h * 0.25);
    minaret(w * 0.3, h * 0.72);
    dome(w * 0.5, h * 0.36, h * 0.3);
    minaret(w * 0.7, h * 0.72);
    dome(w * 0.84, h * 0.2, h * 0.25);
    canvas.drawRect(Rect.fromLTWH(0, b - h * 0.18, w, h * 0.18), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
