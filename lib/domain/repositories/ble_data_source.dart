import 'dart:async';

import 'package:incyca/domain/models/ble_packet.dart';

abstract class BleDataSource {
  /// Stream of parsed BLE packets (parsing happens off-thread in infrastructure).
  Stream<BlePacket> get packetStream;

  /// Start scanning and connecting to the target device.
  Future<void> startListening();

  /// Stop listening and disconnect.
  Future<void> stopListening();
}
