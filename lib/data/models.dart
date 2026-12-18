enum SignalStatus { ok, simulated, stale, fault }
enum Severity { warning, critical }
enum ConnState { disconnected, connecting, connected }

/// A discovered CarSight peripheral, independent of the BLE plugin.
class CarSightDevice {
  final String id;
  final String name;
  final int rssi;

  const CarSightDevice({required this.id, required this.name, required this.rssi});
}
enum Maneuver {
  clear, straight, left, right, slightLeft, slightRight, uTurn, roundabout, arrive
} // order matches the BLE spec (0..8)

class Signal {
  final double? value;
  final SignalStatus status;
  const Signal(this.value, this.status);
  const Signal.stale() : value = null, status = SignalStatus.stale;

  bool get isValid =>
      value != null &&
          (status == SignalStatus.ok || status == SignalStatus.simulated);

  String text([int decimals = 0]) =>
      isValid ? value!.toStringAsFixed(decimals) : '– –';

  String? get tag => switch (status) {
    SignalStatus.ok => null,
    SignalStatus.simulated => 'SIM',
    SignalStatus.stale => 'NO DATA',
    SignalStatus.fault => 'SENSOR FAULT',
  };
}

class CarWarning {
  final String title;
  final String message;
  final Severity severity;
  const CarWarning(this.title, this.message, this.severity);
}

class NavInstruction {
  final Maneuver maneuver;
  final int distanceM;
  final String street;
  const NavInstruction(this.maneuver, this.distanceM, this.street);
}

class TripStats {
  final double distanceKm;
  final Duration duration;
  final double avgKmh;
  final double maxKmh;
  const TripStats(this.distanceKm, this.duration, this.avgKmh, this.maxKmh);
}

class CarState {
  final ConnState conn;
  final bool demo;
  final bool diagnosticsOk;
  final int backendVersion;
  final Signal speed, rpm, temp, battery, fuel;
  final List<CarWarning> warnings;
  final NavInstruction? nav;
  final TripStats trip;

  const CarState({
    required this.conn,
    required this.demo,
    required this.diagnosticsOk,
    required this.backendVersion,
    required this.speed,
    required this.rpm,
    required this.temp,
    required this.battery,
    required this.fuel,
    required this.warnings,
    required this.nav,
    required this.trip,
  });

  factory CarState.initial() => const CarState(
    conn: ConnState.disconnected,
    demo: true,
    diagnosticsOk: true,
    backendVersion: 1,
    speed: Signal.stale(),
    rpm: Signal.stale(),
    temp: Signal.stale(),
    battery: Signal.stale(),
    fuel: Signal.stale(),
    warnings: [],
    nav: null,
    trip: TripStats(0, Duration.zero, 0, 0),
  );
}