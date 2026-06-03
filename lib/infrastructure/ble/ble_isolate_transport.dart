import 'dart:async';
import 'dart:isolate';

import 'package:incyca/domain/models/ble_packet.dart';

/// Abstraction over isolate port communication for testability.
abstract class BleIsolateTransport {
  Future<void> open();
  void sendBytes(List<int> bytes);
  Stream<BlePacket> get parsedPackets;
  Future<void> close();
}

typedef IsolateSpawner = Future<Isolate> Function(
  void Function(SendPort message) entryPoint,
  SendPort message,
);

/// Spawns the isolate worker and bridges [SendPort]/[ReceivePort] traffic.
class IsolateBleTransport implements BleIsolateTransport {
  IsolateBleTransport({IsolateSpawner? spawnIsolate})
      : _spawnIsolate = spawnIsolate ?? Isolate.spawn;

  final IsolateSpawner _spawnIsolate;

  ReceivePort? _mainReceivePort;
  SendPort? _workerSendPort;
  Isolate? _isolate;
  StreamController<BlePacket>? _packetController;
  StreamSubscription<dynamic>? _portSubscription;

  @override
  Stream<BlePacket> get parsedPackets {
    final controller = _packetController;
    if (controller == null) {
      throw StateError('Transport is not open');
    }
    return controller.stream;
  }

  @override
  Future<void> open() async {
    if (_mainReceivePort != null) return;

    final mainReceivePort = ReceivePort();
    _mainReceivePort = mainReceivePort;
    _packetController = StreamController<BlePacket>.broadcast();

    final workerReady = Completer<void>();

    _portSubscription = mainReceivePort.listen((message) {
      if (message is SendPort) {
        _workerSendPort = message;
        if (!workerReady.isCompleted) {
          workerReady.complete();
        }
        return;
      }
      if (message is BlePacket) {
        _packetController?.add(message);
      }
    });

    _isolate = await _spawnIsolate(
      bleIsolateWorkerEntry,
      mainReceivePort.sendPort,
    );

    await workerReady.future;
  }

  @override
  void sendBytes(List<int> bytes) {
    final sendPort = _workerSendPort;
    if (sendPort == null) {
      throw StateError('Transport is not open');
    }
    sendPort.send(bytes);
  }

  @override
  Future<void> close() async {
    _workerSendPort?.send(null);
    await _portSubscription?.cancel();
    await _packetController?.close();
    _mainReceivePort?.close();
    _isolate?.kill(priority: Isolate.immediate);
    _workerSendPort = null;
    _mainReceivePort = null;
    _isolate = null;
    _packetController = null;
    _portSubscription = null;
  }
}

/// Top-level isolate entry point. Parses incoming byte arrays off the UI thread.
void bleIsolateWorkerEntry(SendPort mainSendPort) {
  final workerReceivePort = ReceivePort();
  mainSendPort.send(workerReceivePort.sendPort);

  workerReceivePort.listen((message) {
    if (message == null) {
      workerReceivePort.close();
      return;
    }
    if (message is List<int>) {
      mainSendPort.send(BlePacket.fromBytes(message));
    }
  });
}
