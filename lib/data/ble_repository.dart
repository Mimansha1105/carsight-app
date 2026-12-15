import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'carsight_repository.dart';
import 'models.dart';
import 'nav_codec.dart';

class _Rec {
  final double? value;
  final SignalStatus status;
  final int tsNs;
  final DateTime rx;
  _Rec(this.value, this.status, this.tsNs, this.rx);
}

class BleRepository implements CarSightRepository {
  // ---- EDIT THESE to match the backend --------------------------------
  static const deviceName = 'CarSight';
  static final serviceUuid = Guid('4f0a0000-6c2b-4d1e-9a3f-2b7c8e5d1a60');
  static final navUuid = Guid('4f0a0004-6c2b-4d1e-9a3f-2b7c8e5d1a60');

  static const sidSpeed = 'speed';
  static const sidRpm = 'rpm';
  static const sidTemp = 'engine_temp';
  static const sidBattery = 'battery_voltage';
  static const sidFuel = 'fuel_level';

  static const staleAfter = Duration(milliseconds: 1000);
  // ---------------------------------------------------------------------

  final _controller = StreamController<CarState>.broadcast();
  late CarState _state;
  Timer? _timer;

  ConnState _conn = ConnState.disconnected;
  BluetoothDevice? _device;
  BluetoothCharacteristic? _navChar;
  final List<StreamSubscription> _subs = [];
  final Map<String, String> _buffers = {};
  final Map<String, _Rec> _records = {};

  NavInstruction? _nav;
  DateTime? _navAt;

  DateTime? _tripStart;
  DateTime _lastTick = DateTime.now();
  double _distKm = 0, _maxSpeed = 0, _speedSum = 0;
  int _samples = 0;

  BleRepository() {
    _state = CarState.initial();
    _timer = Timer.periodic(const Duration(milliseconds: 100), (_) => _tick());
  }

  @override
  CarState get current => _state;
  @override
  Stream<CarState> get stream => _controller.stream;

  // ------------------------------------------------------------ connect
  @override
  Future<void> connect() async {
    if (_conn != ConnState.disconnected) return;
    _conn = ConnState.connecting;
    try {
      await [Permission.bluetoothScan, Permission.bluetoothConnect, Permission.locationWhenInUse]
          .request();
      final adapter = await FlutterBluePlus.adapterState.first;
      if (adapter != BluetoothAdapterState.on) throw 'Bluetooth is off';

      final device = await _scan();
      _device = device;
      await device.connect(timeout: const Duration(seconds: 15), mtu: 185);

      _subs.add(device.connectionState.listen((s) {
        if (s == BluetoothConnectionState.disconnected) _linkLost();
      }));

      final services = await device.discoverServices();
      final service = services.firstWhere((s) => s.uuid == serviceUuid);
      for (final c in service.characteristics) {
        if (c.uuid == navUuid) _navChar = c;
        if (c.properties.notify || c.properties.indicate) {
          await c.setNotifyValue(true);
          _subs.add(c.onValueReceived.listen((bytes) => _onBytes(c.uuid.str, bytes)));
        }
      }
      _tripStart ??= DateTime.now();
      _conn = ConnState.connected;
    } catch (e) {
      await _cleanup();
      _conn = ConnState.disconnected;
    }
  }

  Future<BluetoothDevice> _scan() async {
    final found = Completer<BluetoothDevice>();
    final sub = FlutterBluePlus.scanResults.listen((results) {
      if (results.isNotEmpty && !found.isCompleted) found.complete(results.first.device);
    });
    try {
      await FlutterBluePlus.startScan(
          withNames: [deviceName], timeout: const Duration(seconds: 10));
      return await found.future.timeout(const Duration(seconds: 10));
    } finally {
      await FlutterBluePlus.stopScan();
      await sub.cancel();
    }
  }

  @override
  Future<void> disconnect() async {
    await _device?.disconnect();
    await _cleanup();
    _conn = ConnState.disconnected;
  }

  void _linkLost() {
    _cleanup();
    _conn = ConnState.disconnected;
  }

  Future<void> _cleanup() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    _navChar = null;
    _buffers.clear();
    _records.clear();
    _nav = null; // spec: nav cleared on phone disconnect
  }

  // ------------------------------------------------------------ read
  void _onBytes(String key, List<int> bytes) {
    var buf = (_buffers[key] ?? '') + utf8.decode(bytes, allowMalformed: true);
    final t = buf.trimLeft();
    if (t.isNotEmpty && !t.startsWith('{') && !t.startsWith('[')) {
      _buffers[key] = ''; // not JSON (e.g. a binary characteristic) – ignore
      return;
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(buf);
    } catch (_) {
      _buffers[key] = buf.length > 4096 ? '' : buf; // wait for the next fragment
      return;
    }
    _buffers[key] = '';
    if (decoded is List) {
      for (final e in decoded) {
        _ingest(e);
      }
    } else {
      _ingest(decoded);
    }
  }

  void _ingest(dynamic e) {
    if (e is! Map) return;
    final sid = e['sid']?.toString();
    if (sid == null) return;
    final raw = e['value'];
    final value = raw is num ? raw.toDouble() : double.tryParse(raw?.toString() ?? '');
    final ts = (e['ts_ns'] as num?)?.toInt() ?? 0;
    final prev = _records[sid];
    if (prev != null && ts != 0 && ts < prev.tsNs) return; // out-of-order
    _records[sid] = _Rec(value, _parseStatus(e['stat']), ts, DateTime.now());
  }

  /// 0 LIVE, 1 SIMULATED, 2 STALE, 3 FAULT (ints or names). Unknown -> stale.
  SignalStatus _parseStatus(dynamic s) {
    if (s is num) {
      switch (s.toInt()) {
        case 0: return SignalStatus.live;
        case 1: return SignalStatus.simulated;
        case 3: return SignalStatus.fault;
        default: return SignalStatus.stale;
      }
    }
    switch (s?.toString().toLowerCase()) {
      case 'live': return SignalStatus.live;
      case 'simulated':
      case 'sim': return SignalStatus.simulated;
      case 'fault': return SignalStatus.fault;
      default: return SignalStatus.stale;
    }
  }

  Signal _signal(String sid, DateTime now) {
    final r = _records[sid];
    if (_conn != ConnState.connected || r == null) return const Signal.stale();
    if (now.difference(r.rx) > staleAfter) return const Signal.stale();
    switch (r.status) {
      case SignalStatus.stale: return const Signal.stale();
      case SignalStatus.fault: return const Signal(null, SignalStatus.fault);
      default: return Signal(r.value, r.status);
    }
  }

  // ------------------------------------------------------------ write
  @override
  Future<void> sendNavigation(NavInstruction nav) async {
    final c = _navChar;
    if (_conn != ConnState.connected || c == null) return;
    try {
      await c.write(encodeNavigation(nav), withoutResponse: false);
      if (nav.maneuver == Maneuver.clear) {
        _nav = null;
      } else {
        _nav = nav;
        _navAt = DateTime.now();
      }
    } catch (_) {
      // write rejected by the backend – keep UI state unchanged
    }
  }

  @override
  void playScenario(DemoScenario scenario) {
    // Demo scenarios belong to the backend; nothing to do over BLE.
  }

  // ------------------------------------------------------------ state
  void _tick() {
    final now = DateTime.now();
    if (_nav != null && now.difference(_navAt!) > const Duration(seconds: 30)) _nav = null;

    final speed = _signal(sidSpeed, now);
    final rpm = _signal(sidRpm, now);
    final temp = _signal(sidTemp, now);
    final battery = _signal(sidBattery, now);
    final fuel = _signal(sidFuel, now);

    final dt = now.difference(_lastTick).inMilliseconds / 1000;
    _lastTick = now;
    if (speed.isValid) {
      _distKm += speed.value! / 3600 * dt;
      _maxSpeed = math.max(_maxSpeed, speed.value!);
      _speedSum += speed.value!;
      _samples++;
    }

    _state = CarState(
      conn: _conn,
      demo: [speed, rpm, temp].any((s) => s.status == SignalStatus.simulated),
      diagnosticsOk: true, // placeholder until the backend sends diagnostics
      backendVersion: 1, // placeholder
      speed: speed,
      rpm: rpm,
      temp: temp,
      battery: battery,
      fuel: fuel,
      warnings: _conn == ConnState.connected ? _warnings(speed, temp, battery, fuel) : const [],
      nav: _nav,
      trip: TripStats(
        _distKm,
        _tripStart == null ? Duration.zero : now.difference(_tripStart!),
        _samples == 0 ? 0 : _speedSum / _samples,
        _maxSpeed,
      ),
    );
    _controller.add(_state);
  }

  List<CarWarning> _warnings(Signal speed, Signal temp, Signal battery, Signal fuel) {
    final w = <CarWarning>[];
    if (fuel.status == SignalStatus.fault) {
      w.add(const CarWarning('Sensor fault', 'Fuel sensor out of range', Severity.warning));
    } else if (fuel.isValid && fuel.value! < 8) {
      w.add(const CarWarning('Fuel critical', 'Refuel immediately', Severity.critical));
    } else if (fuel.isValid && fuel.value! < 15) {
      w.add(const CarWarning('Low fuel', 'Refuel soon', Severity.warning));
    }
    if (battery.isValid && battery.value! < 11.8) {
      w.add(const CarWarning('Low battery voltage', 'Check charging system', Severity.warning));
    } else if (battery.isValid && battery.value! > 14.8) {
      w.add(const CarWarning('High battery voltage', 'Check alternator', Severity.warning));
    }
    if (speed.isValid && speed.value! > 120) {
      w.add(const CarWarning('Overspeed', 'Reduce your speed', Severity.warning));
    }
    if (temp.isValid && temp.value! > 105) {
      w.add(const CarWarning('Engine overheating', 'Stop safely and let the engine cool', Severity.critical));
    }
    w.sort((a, b) => b.severity.index.compareTo(a.severity.index));
    return w;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cleanup();
    _controller.close();
  }
}