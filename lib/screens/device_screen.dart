import 'package:material_ui/material_ui.dart';
import '../core/theme.dart';
import '../data/carsight_repository.dart';
import '../data/locator.dart';
import '../data/models.dart';

class DeviceScreen extends StatefulWidget {
  const DeviceScreen({super.key});

  @override
  State<DeviceScreen> createState() => _DeviceScreenState();
}

class _DeviceScreenState extends State<DeviceScreen> {
  List<CarSightDevice> _devices = const [];
  bool _scanning = false;
  String? _connectingId;
  String? _error;

  Future<void> _scan() async {
    if (_scanning || _connectingId != null) return;
    setState(() {
      _scanning = true;
      _error = null;
      _devices = const [];
    });
    try {
      final devices = await repo.scanDevices();
      if (!mounted) return;
      setState(() => _devices = devices);
      if (devices.isEmpty) {
        setState(() => _error = 'No CarSight devices found. Make sure the dashboard is advertising.');
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _connect(CarSightDevice device) async {
    if (_connectingId != null) return;
    setState(() {
      _connectingId = device.id;
      _error = null;
    });
    try {
      await repo.connectToDevice(device.id);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _connectingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<CarState>(
      stream: repo.stream,
      initialData: repo.current,
      builder: (context, snap) {
        final state = snap.data!;
        final connected = state.conn == ConnState.connected;
        final busy = state.conn == ConnState.connecting || _connectingId != null;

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
                  const Expanded(child: Text('CarSight', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
                  Text(
                    switch (state.conn) {
                      ConnState.connected => 'Connected',
                      ConnState.connecting => 'Connecting…',
                      ConnState.disconnected => 'Disconnected',
                    },
                    style: const TextStyle(color: AppColors.muted),
                  ),
                ]),
                if (connected) ...[
                  const SizedBox(height: 12),
                  const Text('Connected to vehicle', style: TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await repo.disconnect();
                        if (mounted) setState(() {});
                      },
                      icon: const Icon(Icons.link_off),
                      label: const Text('Disconnect'),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: (_scanning || busy) ? null : _scan,
                      icon: _scanning
                          ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.bluetooth_searching),
                      label: Text(_scanning ? 'Scanning…' : 'Scan for CarSight devices'),
                    ),
                  ),
                ],
              ]),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.errorContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
              ),
            ],
            if (!connected) ...[
              const SizedBox(height: 20),
              Row(children: [
                const Expanded(child: Text('Available vehicles', style: TextStyle(fontWeight: FontWeight.w600))),
                Text('${_devices.length} found', style: const TextStyle(color: AppColors.muted)),
              ]),
              const SizedBox(height: 8),
              if (_devices.isEmpty && !_scanning)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 20),
                  child: Center(child: Text('Scan to find nearby CarSight dashboards', style: TextStyle(color: AppColors.muted))),
                ),
              ..._devices.map((device) => Card(
                color: AppColors.card,
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.directions_car)),
                  title: Text(device.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${device.id}  •  RSSI ${device.rssi} dBm'),
                  trailing: _connectingId == device.id
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.chevron_right),
                  enabled: !busy,
                  onTap: busy ? null : () => _connect(device),
                ),
              )),
            ],
            const SizedBox(height: 16),
            _Row('Mode', state.demo ? 'Demo' : 'Normal'),
            _Row('Diagnostics', state.diagnosticsOk ? 'Passed' : 'Failed'),
            _Row('Backend version', 'v${state.backendVersion}'),
            const SizedBox(height: 16),
            const Text('Signal status', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            _Row('Fuel level', state.fuel.tag ?? 'LIVE'),
            _Row('Battery voltage', state.battery.tag ?? 'LIVE'),
            _Row('Speed', state.speed.tag ?? 'LIVE'),
            _Row('RPM', state.rpm.tag ?? 'LIVE'),
            _Row('Engine temp', state.temp.tag ?? 'LIVE'),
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
