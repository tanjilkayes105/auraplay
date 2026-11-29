import 'dart:math' as m;
import 'package:flutter/material.dart';

/// 10 shapes x 11 effects = 110 animated progress bar styles.
const kBarShapes = 10, kBarEffects = 11, kBarStyles = kBarShapes * kBarEffects;

class AuraProgressBar extends StatefulWidget {
  final int style; final double progress, height; final Color color; final ValueChanged<double>? onSeek;
  const AuraProgressBar({super.key, required this.style, required this.progress, required this.color, this.onSeek, this.height = 36});
  @override State<AuraProgressBar> createState() => _BarState();
}
class _BarState extends State<AuraProgressBar> with SingleTickerProviderStateMixin {
  late final c = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  @override void dispose() { c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, b) {
        void seek(Offset p) => widget.onSeek?.call((p.dx / b.maxWidth).clamp(0.0, 1.0));
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => seek(d.localPosition),
          onHorizontalDragUpdate: (d) => seek(d.localPosition),
          child: AnimatedBuilder(
              animation: c,
              builder: (_, __) => CustomPaint(
                  size: Size(b.maxWidth, widget.height),
                  painter: _P(widget.style % kBarStyles, widget.progress.clamp(0.0, 1.0), widget.color, c.value))),
        );
      });
}

class _P extends CustomPainter {
  final int style; final double p, t; final Color color;
  _P(this.style, this.p, this.color, this.t);
  int get shape => style % 10;
  int get fx => style ~/ 10;

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height, mid = h / 2, tau = 2 * m.pi;
    var sw = shape == 1 ? 10.0 : 4.0;
    if (fx == 5) sw *= 1 + .35 * m.sin(t * tau);
    Color colAt(double x) {
      if (fx == 3) return HSVColor.fromAHSV(1, (t * 360 + x / w * 120) % 360, .7, 1).toColor();
      if (fx == 7) return Color.lerp(color, Colors.white, x / w)!;
      if (fx == 1) return color.withOpacity(.65 + .35 * m.sin(t * tau));
      return color;
    }
    Paint mk(double width, Color col, {double blur = 0}) {
      final pa = Paint()..style = PaintingStyle.stroke..strokeWidth = width..strokeCap = StrokeCap.round..color = col;
      if (blur > 0) pa.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
      return pa;
    }
    final off = mk(sw, Colors.white24);
    final on = mk(sw, colAt(w * p));
    if (fx == 3 || fx == 7) on.shader = LinearGradient(colors: [colAt(0), colAt(w)]).createShader(Rect.fromLTWH(0, 0, w, h));
    final glow = (fx == 2 || fx == 8) ? mk(sw + 5, color, blur: 8) : null;

    double yAt(double x) {
      switch (shape) {
        case 4: return mid + h * .28 * m.sin(x * .07 + t * tau);
        case 5: final k = (x / 14) % 2; return mid + (k < 1 ? k : 2 - k) * h * .5 - h * .25;
        case 8: return mid + ((x / (w / 6)).floor() - 3) * h * .12;
        case 9:
          final u = (x % 64) / 64;
          if (u < .35 || u > .65) return mid;
          if (u < .45) return mid - h * .4 * ((u - .35) / .1);
          if (u < .55) return mid - h * .4 + h * .8 * ((u - .45) / .1);
          return mid + h * .4 * (1 - (u - .55) / .1);
        default: return mid;
      }
    }

    const pathShapes = {0, 1, 4, 5, 8, 9};
    if (pathShapes.contains(shape)) {
      final path = Path()..moveTo(0, yAt(0));
      for (double x = 2; x <= w; x += 2) { path.lineTo(x, yAt(x)); }
      c.drawPath(path, off);
      c.save();
      c.clipRect(Rect.fromLTWH(0, 0, w * p, h));
      if (glow != null) c.drawPath(path, glow);
      c.drawPath(path, on);
      if (fx == 8) c.drawPath(path, mk(1.5, Colors.white));
      c.restore();
    } else {
      final n = shape == 2 ? 24 : shape == 3 ? 32 : shape == 6 ? 12 : 20;
      for (var i = 0; i < n; i++) {
        final x = (i + .5) * w / n;
        final act = x <= w * p;
        final pa = act ? on : off;
        if (shape == 2) {
          if (act && glow != null) c.drawCircle(Offset(x, mid), 5, Paint()..color = color..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
          c.drawCircle(Offset(x, mid), act ? 3.5 : 2.5, Paint()..color = pa.color..shader = pa.shader);
        } else if (shape == 3) {
          final bh = h * (act ? .25 + .75 * m.sin(i * .7 + t * tau).abs() : .3);
          if (act && glow != null) c.drawLine(Offset(x, mid - bh / 2), Offset(x, mid + bh / 2), glow);
          c.drawLine(Offset(x, mid - bh / 2), Offset(x, mid + bh / 2), pa..strokeWidth = 3);
        } else if (shape == 6) {
          final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, mid), width: w / n - 4, height: h * .5), const Radius.circular(6));
          c.drawRRect(r, Paint()..color = pa.color..shader = pa.shader);
        } else {
          c.drawLine(Offset(x - w / n * .3, mid), Offset(x + w / n * .3, mid), pa);
        }
      }
    }
    if (fx == 4) {
      final x0 = t * (w + 80) - 40;
      c.save();
      c.clipRect(Rect.fromLTWH(0, 0, w * p, h));
      c.drawRect(Rect.fromLTWH(x0, 0, 40, h), Paint()..shader = const LinearGradient(colors: [Colors.transparent, Colors.white54, Colors.transparent]).createShader(Rect.fromLTWH(x0, 0, 40, h)));
      c.restore();
    }
    final tx = w * p;
    final ty = pathShapes.contains(shape) ? yAt(tx) : mid;
    final by = fx == 6 ? -6 * m.sin(t * tau * 2).abs() : 0.0;
    final th = Offset(tx, ty + by);
    if (fx == 9) { final k = (t * 2) % 1; c.drawCircle(th, 7 + 14 * k, mk(2, Colors.white.withOpacity(1 - k))); }
    if (fx == 10) {
      for (var k = 0; k < 6; k++) {
        final x = ((k / 6) + t) % 1 * w * p;
        c.drawCircle(Offset(x, mid + m.sin(k * 2.3 + t * tau * 2) * h * .4), 2, Paint()..color = Colors.white70);
      }
    }
    c.drawCircle(th, 8, Paint()..color = Colors.white);
    c.drawCircle(th, 8, mk(2.5, color));
  }

  @override
  bool shouldRepaint(_P o) => true;
}
