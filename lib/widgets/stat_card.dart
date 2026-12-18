import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/models.dart';

class StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Signal signal;
  final String unit;
  final int decimals;
  final double min;
  final double max;
  final Color? barColor;

  const StatCard({
    super.key,
    required this.icon,
    required this.title,
    required this.signal,
    required this.unit,
    required this.min,
    required this.max,
    this.decimals = 0,
    this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final ok = signal.isValid;
    final frac = ok ? ((signal.value! - min) / (max - min)).clamp(0.0, 1.0).toDouble() : 0.0;
    final color = ok ? (barColor ?? AppColors.accent) : AppColors.muted;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(width: 8),
            Text(title, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ]),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                signal.text(decimals),
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w500,
                  color: ok ? Colors.white : AppColors.muted,
                ),
              ),
              const SizedBox(width: 4),
              Text(unit, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: frac,
              minHeight: 6,
              backgroundColor: Colors.white10,
              color: color,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            signal.tag ?? ' ',
            style: const TextStyle(color: AppColors.warn, fontSize: 11, letterSpacing: 1),
          ),
        ],
      ),
    );
  }
}