import 'package:incyca/domain/models/ble_packet.dart';

/// Receives raw BLE byte arrays on the main thread, delegates parsing to a
/// background isolate, and exposes parsed [BlePacket] values.
abstract class BleIsolateManager {
  /// Parsed packets emitted from the isolate worker.
  Stream<BlePacket> get parsedPackets;

  /// Queues raw bytes for off-thread parsing.
  void sendRawBytes(List<int> bytes);

  /// Spawns the isolate and opens the message channel.
  Future<void> start();

  /// Tears down the isolate and closes the message channel.
  Future<void> stop();
}
