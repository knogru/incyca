import 'package:incyca/domain/models/ble_packet.dart';

abstract class MetricParser {
  /// Parses raw BLE bytes into a structured BlePacket.
  BlePacket parse(List<int> bytes);
}
