import 'dart:convert';
import 'dart:typed_data';
import 'models.dart';

/// Builds the navigation write payload from section 5.4 (little-endian, 7–55 bytes).
Uint8List encodeNavigation(NavInstruction n) {
  var street = n.street;
  var bytes = utf8.encode(street);
  while (bytes.length > 48) {
    street = street.substring(0, street.length - 1);
    bytes = utf8.encode(street);
  }
  final out = ByteData(7 + bytes.length);
  out.setUint8(0, 1); // format version
  out.setUint8(1, n.maneuver.index);
  out.setUint32(2, n.distanceM.clamp(0, 1000000), Endian.little);
  out.setUint8(6, bytes.length);
  final list = out.buffer.asUint8List();
  list.setRange(7, 7 + bytes.length, bytes);
  return list;
}