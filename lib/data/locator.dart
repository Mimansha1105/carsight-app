import 'carsight_repository.dart';
import 'ble_repository.dart';
import 'mock_repository.dart';

const bool useMock = true; // set true to go back to the fake data

final CarSightRepository repo = useMock ? MockRepository() : BleRepository();