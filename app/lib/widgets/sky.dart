import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/prayer_times.dart';

/// Time of day shown in every header's sky.
enum SkyPhase { sunrise, noon, sunset, night }

/// Sunrise from Fajr until Dhuhr, a bright midday sky until Asr, sunset from
/// Asr until Isha, and a starry night after Isha.
SkyPhase skyPhaseFor(AppState? state, [DateTime? now]) {
  final t = now ?? clock();
  if (state != null) {
    try {
      final p = state.prayerTimes(state.today);
      if (t.isBefore(p[PrayerName.fajr])) return SkyPhase.night;
      if (t.isBefore(p[PrayerName.dhuhr])) return SkyPhase.sunrise;
      if (t.isBefore(p[PrayerName.asr])) return SkyPhase.noon;
      if (t.isBefore(p[PrayerName.isha])) return SkyPhase.sunset;
      return SkyPhase.night;
    } catch (_) {}
  }
  final h = t.hour + t.minute / 60;
  if (h < 5) return SkyPhase.night;
  if (h < 12) return SkyPhase.sunrise;
  if (h < 15.5) return SkyPhase.noon;
  if (h < 19.5) return SkyPhase.sunset;
  return SkyPhase.night;
}

class _SkyLook {
  final List<Color> sky;
  final List<double> stops;
  final Offset sun; // as a fraction of the header size
  final double sunR;
  final List<Color> sunCore;
  final Color glow;
  final double clouds;
  final Color skyline, ground;
  final bool moon;
  const _SkyLook(this.sky, this.stops, this.sun, this.sunR, this.sunCore, this.glow, this.clouds, this.skyline, this.ground,
      {this.moon = false});
}

const _looks = {
  SkyPhase.sunrise: _SkyLook([Color(0xFF5A78B8), Color(0xFFC98FA8), Color(0xFFF7B27A), Color(0xFFFCD9A0)], [0, .45, .78, 1],
      Offset(.16, .70), 30, [Color(0xFFFFF6D8), Color(0xFFFFC768)], Color(0xFFFFC86E), .55, Color(0xFF3E4C7E), Color(0xFF2C3866)),
  SkyPhase.noon: _SkyLook([Color(0xFF2E7FD6), Color(0xFF5FA9EC), Color(0xFFA9D6F7), Color(0xFFDDF0FF)], [0, .5, .85, 1],
      Offset(.84, .50), 28, [Color(0xFFFFFFFF), Color(0xFFFFF1A8)], Color(0xFFFFFAC8), .85, Color(0xFF2E6F93), Color(0xFF215774)),
  SkyPhase.sunset: _SkyLook([Color(0xFF23285E), Color(0xFF6B3A7A), Color(0xFFD2556A), Color(0xFFF59A55), Color(0xFFFFC27A)],
      [0, .38, .68, .9, 1], Offset(.80, .66), 30, [Color(0xFFFFE0A8), Color(0xFFFF7A45)], Color(0xFFFF7846), .3, Color(0xFF2A1D45),
      Color(0xFF1B1232)),
  SkyPhase.night: _SkyLook([Color(0xFF07101F), Color(0xFF12234A), Color(0xFF233A6B)], [0, .6, 1], Offset(.84, .50), 20,
      [Color(0xFFFFFBEA), Color(0xFFF3E3A6)], Color(0xFFE9E2B8), 0, Color(0xFF0A1430), Color(0xFF050B1C),
      moon: true),
};

/// Paints the sky, sun (or moon and stars), soft clouds and a mosque skyline.
class SkyPainter extends CustomPainter {
  final SkyPhase phase;
  final bool skyline;

  /// Mirror the scene for right-to-left text, so the sun stays on the side
  /// away from where the text starts.
  final bool rtl;
  const SkyPainter(this.phase, {this.skyline = true, this.rtl = false});

  @override
  void paint(Canvas canvas, Size size) {
    final l = _looks[phase]!;
    final rect = Offset.zero & size;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(colors: l.sky, stops: l.stops, begin: Alignment.topCenter, end: Alignment.bottomCenter)
              .createShader(rect));
    // Short headers (title + tabs) only get the sky colour and a soft glow,
    // so nothing sits behind their text.
    final compact = size.height < 170;
    double fx(double x) => (rtl ? 1 - x : x) * size.width;
    final c = Offset(fx(l.sun.dx), l.sun.dy * size.height);
    if (l.moon) {
      final rnd = math.Random(7);
      final star = Paint()..color = Colors.white.withValues(alpha: 0.75);
      for (var i = 0; i < 40; i++) {
        canvas.drawCircle(Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height * 0.7), rnd.nextDouble() * 1.3 + 0.3, star);
      }
    }
    // Glow, halo and core.
    canvas.drawCircle(
        c,
        l.sunR * 3.4,
        Paint()
          ..shader = RadialGradient(colors: [l.glow.withValues(alpha: compact ? 0.45 : 0.75), l.glow.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: c, radius: l.sunR * 3.4)));
    if (compact) return;
    canvas.drawCircle(
        c,
        l.sunR,
        Paint()
          ..shader = RadialGradient(colors: l.sunCore, center: const Alignment(-0.25, -0.3))
              .createShader(Rect.fromCircle(center: c, radius: l.sunR)));
    if (l.moon) {
      // Crescent: cut the disc with a circle in the sky colour.
      canvas.drawCircle(c + Offset((rtl ? -1 : 1) * l.sunR * 0.45, -l.sunR * 0.2), l.sunR * 0.9, Paint()..color = l.sky[1]);
    }
    if (l.clouds > 0) {
      final cloud = Paint()
        ..color = Colors.white.withValues(alpha: l.clouds)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);
      void puff(double x, double y, double w) {
        final o = Offset(fx(x) - (rtl ? w : 0), y * size.height);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx, o.dy, w, w * 0.22), Radius.circular(w * 0.11)), cloud);
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(o.dx + w * 0.25, o.dy - w * 0.1, w * 0.5, w * 0.25), Radius.circular(w * 0.13)),
            cloud);
      }

      puff(.04, .60, 100);
      puff(.48, .70, 80);
    }
    if (skyline && !compact) {
      final h = math.min(90.0, size.height * 0.36);
      _skyline(canvas, size, h, Paint()..color = l.skyline.withValues(alpha: 0.9));
      final ground = Path()
        ..moveTo(0, size.height)
        ..lineTo(0, size.height - h * 0.13)
        ..quadraticBezierTo(size.width * 0.5, size.height - h * 0.2, size.width, size.height - h * 0.13)
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(ground, Paint()..color = l.ground);
    }
  }

  void _skyline(Canvas canvas, Size size, double h, Paint p) {
    final w = size.width, b = size.height;
    void dome(double cx, double r, double baseH) {
      canvas.drawRect(Rect.fromLTWH(cx - r, b - baseH, r * 2, baseH), p);
      canvas.drawArc(Rect.fromCircle(center: Offset(cx, b - baseH), radius: r), math.pi, math.pi, true, p);
      canvas.drawRect(Rect.fromLTWH(cx - 1, b - baseH - r - 8, 2, 8), p);
    }

    void minaret(double cx, double mw, double mh) {
      canvas.drawRect(Rect.fromLTWH(cx - mw / 2, b - mh, mw, mh), p);
      final cone = Path()
        ..moveTo(cx - mw * 0.7, b - mh)
        ..lineTo(cx, b - mh - mw * 2)
        ..lineTo(cx + mw * 0.7, b - mh)
        ..close();
      canvas.drawPath(cone, p);
    }

    dome(w * 0.14, h * 0.2, h * 0.25);
    minaret(w * 0.27, 8, h * 0.72);
    dome(w * 0.43, h * 0.38, h * 0.3);
    minaret(w * 0.6, 8, h * 0.72);
    dome(w * 0.74, h * 0.2, h * 0.25);
    canvas.drawRect(Rect.fromLTWH(0, b - h * 0.18, w, h * 0.18), p);
  }

  @override
  bool shouldRepaint(covariant SkyPainter old) => old.phase != phase || old.skyline != skyline || old.rtl != rtl;
}
