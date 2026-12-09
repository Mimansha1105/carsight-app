import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../data/carsight_repository.dart';
import '../data/locator.dart';
import '../data/models.dart';

class DeviceScreen extends StatelessWidget {
  const DeviceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CarState>(
      stream: repo.stream,
      initialData: repo.current,
      builder: (context, snap) {
        final s = snap.data!;
        final connected = s.conn == ConnState.connected;
        final busy = s.conn == ConnState.connecting;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Vehicle', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20)),
              child: Column(children: [
                Row(children: [
                  const Icon(Icons.bluetooth, color: AppColors.accentBright),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('CarSight', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  ),
                  Text(
                    switch (s.conn) {
                      ConnState.connected => 'Connected',
                      ConnState.connecting => 'Connecting…',
                      ConnState.disconnected => 'Disconnected',
                    },
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ]),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: busy ? null : () => connected ? repo.disconnect() : repo.connect(),
                    child: Text(connected ? 'Disconnect' : 'Connect'),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            _Row('Mode', s.demo ? 'Demo' : 'Normal'),
            _Row('Diagnostics', s.diagnosticsOk ? 'Passed' : 'Failed'),
            _Row('Backend version', 'v${s.backendVersion}'),
            const SizedBox(height: 16),
            const Text('Signal status', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _Row('Fuel level', s.fuel.tag ?? 'LIVE'),
            _Row('Battery voltage', s.battery.tag ?? 'LIVE'),
            _Row('Speed', s.speed.tag ?? 'LIVE'),
            _Row('RPM', s.rpm.tag ?? 'LIVE'),
            _Row('Engine temp', s.temp.tag ?? 'LIVE'),
            const SizedBox(height: 20),
            const Text('Demo scenarios', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              _Scenario('Low fuel', DemoScenario.lowFuel, connected),
              _Scenario('Overspeed', DemoScenario.overspeed, connected),
              _Scenario('Overheat', DemoScenario.overheat, connected),
              _Scenario('Sensor fault', DemoScenario.sensorFault, connected),
            ]),
          ],
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        Expanded(child: Text(label, style: const TextStyle(color: AppColors.muted))),
        Text(value),
      ]),
    );
  }
}

class _Scenario extends StatelessWidget {
  final String label;
  final DemoScenario scenario;
  final bool enabled;
  const _Scenario(this.label, this.scenario, this.enabled);

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      onPressed: enabled ? () => repo.playScenario(scenario) : null,
    );
  }
}