import 'package:flutter/material.dart';
import 'app.dart';
import 'data/locator.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  repo.connect(); // mock connects after 1.5 s
  runApp(const CarSightApp());
}