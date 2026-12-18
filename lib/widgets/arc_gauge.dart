import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/models.dart';

class ArcGauge extends StatelessWidget {
  final Signal signal;
  final double max;
  final String unit;
  final String label;
  final double size;
  final Color color;

  const ArcGauge({
    super.key,
    required this.signal,
    required this.max,
    required this.unit,
    required this.label,
    this.size = 260,
    this.color = AppColors.accentBright,
  });

  @override
  Widget build(BuildContext context) {
    final active = signal.isValid;
    final fraction = active ? (signal.value! / max).clamp(0.0, 1.0).toDouble() : 0.0;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _GaugePainter(fraction, active ? color : AppColors.muted, active),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                signal.text(),
                style: TextStyle(
                  fontSize: size * 0.30,
                  fontWeight: FontWeight.w300,
                  color: active ? Colors.white : AppColors.muted,
                  height: 1,
                ),
              ),
              Text(unit, style: const TextStyle(color: AppColors.muted, fontSize: 16)),
              const SizedBox(height: 6),
              Text(
                signal.tag ?? label,
                style: TextStyle(
                  color: signal.tag == null ? AppColors.muted : AppColors.warn,
                  fontSize: 12,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double fraction;
  final Color color;
  final bool active;
  _GaugePainter(this.fraction, this.color, this.active);

  @override
  void paint(Canvas canvas, Size s) {
    final stroke = s.width * 0.07;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, s.width - stroke, s.height - stroke);
    const start = 3 * math.pi / 4;
    const sweep = 3 * math.pi / 2;

    final bg = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = Colors.white10;
    canvas.drawArc(rect, start, sweep, false, bg);

    if (active && fraction > 0) {
      final fg = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: start,
          endAngle: start + sweep,
          colors: [AppColors.accent, color],
          transform: const GradientRotation(0),
        ).createShader(rect);
      canvas.drawArc(rect, start, sweep * fraction, false, fg);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.fraction != fraction || old.color != color || old.active != active;
}