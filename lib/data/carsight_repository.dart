import 'models.dart';

enum DemoScenario { none, lowFuel, overspeed, overheat, sensorFault }

/// The UI only talks to this interface.
/// Later: create BleRepository implements CarSightRepository.
abstract class CarSightRepository {
  CarState get current;
  Stream<CarState> get stream;
  Future<void> connect();
  Future<void> disconnect();
  Future<void> sendNavigation(NavInstruction nav);
  void playScenario(DemoScenario scenario);
  void dispose();
}