import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/locator.dart';
import '../data/models.dart';
import '../widgets/arc_gauge.dart';
import '../widgets/stat_card.dart';
import '../widgets/warning_banner.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CarState>(
      stream: repo.stream,
      initialData: repo.current,
      builder: (context, snap) {
        final s = snap.data!;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            _Header(conn: s.conn),
            if (s.demo) const _DemoBanner(),
            ...s.warnings.take(3).map((w) => WarningBanner(warning: w)),
            const SizedBox(height: 8),
            Center(
              child: ArcGauge(signal: s.speed, max: 180, unit: 'km/h', label: 'SPEED'),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: StatCard(
                  icon: Icons.local_gas_station,
                  title: 'Fuel',
                  signal: s.fuel,
                  unit: '%',
                  min: 0,
                  max: 10,
                  barColor: (s.fuel.value ?? 10) < 1 ? AppColors.crit : AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  icon: Icons.battery_charging_full,
                  title: 'Battery',
                  signal: s.battery,
                  unit: 'V',
                  decimals: 1,
                  min: 9,
                  max: 180,
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: StatCard(
                  icon: Icons.thermostat,
                  title: 'Engine temp',
                  signal: s.temp,
                  unit: '°C',
                  min: 20,
                  max: 180,
                  barColor: (s.temp.value ?? 0) > 150 ? AppColors.crit : AppColors.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  icon: Icons.settings,
                  title: 'RPM',
                  signal: s.rpm,
                  unit: 'rpm',
                  min: 0,
                  max: 4000,
                ),
              ),
            ]),
          ],
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  final ConnState conn;
  const _Header({required this.conn});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (conn) {
      ConnState.connected => ('Connected', AppColors.accentBright),
      ConnState.connecting => ('Connecting…', AppColors.warn),
      ConnState.disconnected => ('Disconnected', AppColors.muted),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.directions_car_filled, color: AppColors.accentBright),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('CarSight', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
            Text('Digital instrument cluster', style: TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(children: [
            Icon(Icons.bluetooth, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(color: color, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }
}

class _DemoBanner extends StatelessWidget {
  const _DemoBanner();
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(vertical: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.warn.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text('DEMO MODE',
          style: TextStyle(color: AppColors.warn, letterSpacing: 2, fontSize: 12)),
    );
  }
}