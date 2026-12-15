import 'dart:convert';
import 'dart:typed_data';
import 'models.dart';

Uint8List encodeNavigation(NavInstruction n) {
  final json = jsonEncode({
    'man': n.maneuver.index,
    'dist_m': n.distanceM.toDouble(),
  });
  return Uint8List.fromList(utf8.encode(json));
}