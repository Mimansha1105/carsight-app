import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/models.dart';

class WarningBanner extends StatelessWidget {
  final CarWarning warning;
  const WarningBanner({super.key, required this.warning});

  @override
  Widget build(BuildContext context) {
    final crit = warning.severity == Severity.critical;
    final color = crit ? AppColors.crit : AppColors.warn;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Row(children: [
        Icon(crit ? Icons.error : Icons.warning_amber_rounded, color: color),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(warning.title,
                style: TextStyle(color: color, fontWeight: FontWeight.w600)),
            Text(warning.message,
                style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),
      ]),
    );
  }
}