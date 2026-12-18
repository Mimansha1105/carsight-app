import 'package:material_ui/material_ui.dart';
import 'core/theme.dart';
import 'screens/shell.dart';

class CarSightApp extends StatelessWidget {
  const CarSightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CarSight',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const Shell(),
    );
  }
}