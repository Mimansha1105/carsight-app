import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/locator.dart';
import '../data/models.dart';

IconData maneuverIcon(Maneuver m) => switch (m) {
  Maneuver.clear => Icons.navigation,
  Maneuver.straight => Icons.arrow_upward,
  Maneuver.left => Icons.turn_left,
  Maneuver.right => Icons.turn_right,
  Maneuver.slightLeft => Icons.turn_slight_left,
  Maneuver.slightRight => Icons.turn_slight_right,
  Maneuver.uTurn => Icons.u_turn_left,
  Maneuver.roundabout => Icons.roundabout_left,
  Maneuver.arrive => Icons.flag,
};

String formatDistance(int m) =>
    m >= 1000 ? '${(m / 1000).toStringAsFixed(1)} km' : '$m m';

class NavigationScreen extends StatelessWidget {
  const NavigationScreen({super.key});

  static const _samples = [
    NavInstruction(Maneuver.left, 250, 'MG Road'),
    NavInstruction(Maneuver.right, 800, 'Marine Drive'),
    NavInstruction(Maneuver.roundabout, 120, 'Vyttila Junction'),
    NavInstruction(Maneuver.slightRight, 1500, 'NH 66'),
    NavInstruction(Maneuver.uTurn, 300, 'Bypass Road'),
    NavInstruction(Maneuver.arrive, 50, 'CUSAT Main Gate'),
  ];

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CarState>(
      stream: repo.stream,
      initialData: repo.current,
      builder: (context, snap) {
        final s = snap.data!;
        final connected = s.conn == ConnState.connected;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Navigation', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              connected ? 'Instructions are shown on the cluster' : 'Connect to the cluster to send directions',
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            _NavCard(nav: s.nav),
            const SizedBox(height: 24),
            const Text('Send test instruction', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final n in _samples)
                  ActionChip(
                    avatar: Icon(maneuverIcon(n.maneuver), size: 18),
                    label: Text(n.street),
                    onPressed: connected ? () => repo.sendNavigation(n) : null,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: connected && s.nav != null
                  ? () => repo.sendNavigation(const NavInstruction(Maneuver.clear, 0, ''))
                  : null,
              icon: const Icon(Icons.close),
              label: const Text('Clear instruction'),
            ),
          ],
        );
      },
    );
  }
}

class _NavCard extends StatelessWidget {
  final NavInstruction? nav;
  const _NavCard({required this.nav});

  @override
  Widget build(BuildContext context) {
    final active = nav != null;
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: active ? AppColors.accent : Colors.white10),
      ),
      child: Row(children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: active ? 0.25 : 0.08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Icon(
            maneuverIcon(nav?.maneuver ?? Maneuver.clear),
            size: 48,
            color: active ? AppColors.accentBright : AppColors.muted,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              active ? formatDistance(nav!.distanceM) : 'No route',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              active ? nav!.street : 'Nothing is being sent',
              style: const TextStyle(color: AppColors.muted, fontSize: 16),
            ),
          ]),
        ),
      ]),
    );
  }
}