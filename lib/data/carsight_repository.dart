import 'models.dart';

enum DemoScenario { none, lowFuel, overspeed, overheat, sensorFault }

/// The UI only talks to this interface.
/// Implementations provide discovery and explicit device selection.
abstract class CarSightRepository {
  CarState get current;
  Stream<CarState> get stream;
  Future<List<CarSightDevice>> scanDevices();
  Future<void> connectToDevice(String deviceId);
  Future<void> disconnect();
  Future<void> sendNavigation(NavInstruction nav);
  void playScenario(DemoScenario scenario);
  void dispose();
}