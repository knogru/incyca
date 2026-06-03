import 'package:incyca/domain/models/ble_packet.dart';
import 'package:incyca/domain/repositories/ble_isolate_manager.dart';
import 'package:incyca/infrastructure/ble/ble_isolate_transport.dart';

/// Concrete [BleIsolateManager] backed by a persistent isolate worker.
class BlePacketParserIsolate implements BleIsolateManager {
  BlePacketParserIsolate({BleIsolateTransport? transport})
      : _transport = transport ?? IsolateBleTransport();

  final BleIsolateTransport _transport;
  bool _isStarted = false;

  @override
  Stream<BlePacket> get parsedPackets => _transport.parsedPackets;

  @override
  Future<void> start() async {
    if (_isStarted) return;
    await _transport.open();
    _isStarted = true;
  }

  @override
  void sendRawBytes(List<int> bytes) {
    if (!_isStarted) {
      throw StateError('BlePacketParserIsolate has not been started');
    }
    _transport.sendBytes(bytes);
  }

  @override
  Future<void> stop() async {
    if (!_isStarted) return;
    await _transport.close();
    _isStarted = false;
  }
}
