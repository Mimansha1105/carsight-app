import 'dart:async';
import 'dart:math' as math;
import 'carsight_repository.dart';
import 'models.dart';

class MockRepository implements CarSightRepository {
  final _controller = StreamController<CarState>.broadcast();
  late CarState _state;
  Timer? _timer;

  ConnState _conn = ConnState.disconnected;
  NavInstruction? _nav;
  DateTime? _navAt;
  DemoScenario _scenario = DemoScenario.none;
  DateTime _scenarioUntil = DateTime.now();
  final DateTime _start = DateTime.now();

  double _t = 0, _fuel = 72, _temp = 45, _distKm = 0, _maxSpeed = 0, _speedSum = 0;
  int _samples = 0;

  MockRepository() {
    _state = CarState.initial();
    _timer = Timer.periodic(const Duration(milliseconds: 200), (_) => _tick()); // 5 Hz
  }

  @override
  CarState get current => _state;
  @override
  Stream<CarState> get stream => _controller.stream;

  @override
  Future<List<CarSightDevice>> scanDevices() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return const [CarSightDevice(id: 'mock-carsight', name: 'CarSight Demo', rssi: -45)];
  }

  @override
  Future<void> connectToDevice(String deviceId) async {
    if (_conn != ConnState.disconnected) return;
    _conn = ConnState.connecting;
    await Future.delayed(const Duration(milliseconds: 1500));
    _conn = ConnState.connected;
  }

  @override
  Future<void> disconnect() async {
    _conn = ConnState.disconnected;
    _nav = null; // spec: nav cleared on phone disconnect
  }

  @override
  Future<void> sendNavigation(NavInstruction nav) async {
    if (_conn != ConnState.connected) return;
    if (nav.maneuver == Maneuver.clear) {
      _nav = null;
    } else {
      _nav = nav;
      _navAt = DateTime.now();
    }
  }

  @override
  void playScenario(DemoScenario s) {
    _scenario = s;
    _scenarioUntil = DateTime.now().add(const Duration(seconds: 8));
    if (s == DemoScenario.lowFuel) _fuel = 7;
  }

  void _tick() {
    final now = DateTime.now();
    _t += 0.2;
    if (_scenario != DemoScenario.none && now.isAfter(_scenarioUntil)) {
      _scenario = DemoScenario.none;
    }
    if (_nav != null && now.difference(_navAt!) > const Duration(seconds: 30)) {
      _nav = null; // spec: clear after 30 s without update
    }

    var speed =
    (62 + 55 * math.sin(_t / 8) + 6 * math.sin(_t * 1.3)).clamp(0.0, 140.0).toDouble();
    if (_scenario == DemoScenario.overspeed) speed = 132;

    if (_scenario == DemoScenario.overheat) {
      _temp = 110;
    } else {
      _temp += (90 - _temp) * 0.004; // warm-up curve
    }

    _fuel -= 0.01;
    if (_fuel < 3) _fuel = 100;
    final rpm = 800 + speed * 28;
    final battery = 12.7 + 0.15 * math.sin(_t / 3);

    _distKm += speed / 3600 * 0.2;
    _maxSpeed = math.max(_maxSpeed, speed);
    _speedSum += speed;
    _samples++;

    final connected = _conn == ConnState.connected;
    final fuelFault = _scenario == DemoScenario.sensorFault;

    final warnings = <CarWarning>[];
    if (connected) {
      if (fuelFault) {
        warnings.add(const CarWarning('Sensor fault', 'Fuel sensor out of range', Severity.warning));
      } else if (_fuel < 8) {
        warnings.add(const CarWarning('Fuel critical', 'Refuel immediately', Severity.critical));
      } else if (_fuel < 15) {
        warnings.add(const CarWarning('Low fuel', 'Refuel soon', Severity.warning));
      }
      if (battery < 11.8) {
        warnings.add(const CarWarning('Low battery voltage', 'Check charging system', Severity.warning));
      } else if (battery > 14.8) {
        warnings.add(const CarWarning('High battery voltage', 'Check alternator', Severity.warning));
      }
      if (speed > 120) {
        warnings.add(const CarWarning('Overspeed', 'Reduce your speed', Severity.warning));
      }
      if (_temp > 105) {
        warnings.add(const CarWarning('Engine overheating', 'Stop safely and let the engine cool', Severity.critical));
      }
      warnings.sort((a, b) => b.severity.index.compareTo(a.severity.index));
    }

    _state = CarState(
      conn: _conn,
      demo: true,
      diagnosticsOk: true,
      backendVersion: 1,
      speed: connected ? Signal(speed, SignalStatus.simulated) : const Signal.stale(),
      rpm: connected ? Signal(rpm, SignalStatus.simulated) : const Signal.stale(),
      temp: connected ? Signal(_temp, SignalStatus.simulated) : const Signal.stale(),
      battery: connected ? Signal(battery, SignalStatus.ok) : const Signal.stale(),
      fuel: !connected
          ? const Signal.stale()
          : fuelFault
          ? const Signal(null, SignalStatus.fault)
          : Signal(_fuel, SignalStatus.ok),
      warnings: warnings,
      nav: _nav,
      trip: TripStats(_distKm, now.difference(_start), _samples == 0 ? 0 : _speedSum / _samples, _maxSpeed),
    );
    _controller.add(_state);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.close();
  }
}