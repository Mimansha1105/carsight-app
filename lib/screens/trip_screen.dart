import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/locator.dart';
import '../data/models.dart';

class TripScreen extends StatelessWidget {
  const TripScreen({super.key});

  String _dur(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m ${s.toString().padLeft(2, '0')}s';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CarState>(
      stream: repo.stream,
      initialData: repo.current,
      builder: (context, snap) {
        final t = snap.data!.trip;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Trip', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(28),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(children: [
                const Text('DISTANCE', style: TextStyle(color: AppColors.muted, letterSpacing: 2, fontSize: 12)),
                const SizedBox(height: 8),
                Text(t.distanceKm.toStringAsFixed(1),
                    style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w300)),
                const Text('km', style: TextStyle(color: AppColors.muted)),
              ]),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _Tile(Icons.timer_outlined, 'Duration', _dur(t.duration))),
              const SizedBox(width: 12),
              Expanded(child: _Tile(Icons.speed, 'Avg speed', '${t.avgKmh.toStringAsFixed(0)} km/h')),
            ]),
            const SizedBox(height: 12),
            _Tile(Icons.flash_on, 'Max speed', '${t.maxKmh.toStringAsFixed(0)} km/h'),
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _Tile(this.icon, this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 18, color: AppColors.accent),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
        ]),
        const SizedBox(height: 10),
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}