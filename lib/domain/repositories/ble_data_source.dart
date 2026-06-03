import 'dart:async';

abstract class BleDataSource {
  /// Stream of raw byte packets received from the BLE device.
  Stream<List<int>> get packetStream;

  /// Start scanning and connecting to the target device.
  Future<void> startListening();

  /// Stop listening and disconnect.
  Future<void> stopListening();
}
