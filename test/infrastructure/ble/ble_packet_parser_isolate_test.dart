import 'dart:async';
import 'dart:isolate';

import 'package:flutter_test/flutter_test.dart';
import 'package:incyca/domain/models/ble_packet.dart';
import 'package:incyca/domain/repositories/ble_isolate_manager.dart';
import 'package:incyca/infrastructure/ble/ble_isolate_transport.dart';
import 'package:incyca/infrastructure/ble/ble_packet_parser_isolate.dart';
import 'package:mocktail/mocktail.dart';

class MockBleIsolateTransport extends Mock implements BleIsolateTransport {}

void main() {
  late MockBleIsolateTransport mockTransport;
  late BlePacketParserIsolate manager;

  setUp(() {
    mockTransport = MockBleIsolateTransport();
    manager = BlePacketParserIsolate(transport: mockTransport);
  });

  group('BlePacketParserIsolate (transport mocked)', () {
    test('start opens the transport once', () async {
      when(() => mockTransport.open()).thenAnswer((_) async {});

      await manager.start();
      await manager.start();

      verify(() => mockTransport.open()).called(1);
    });

    test('sendRawBytes forwards bytes to transport after start', () async {
      when(() => mockTransport.open()).thenAnswer((_) async {});

      await manager.start();
      manager.sendRawBytes([0x01, 0x64]);

      verify(() => mockTransport.sendBytes([0x01, 0x64])).called(1);
    });

    test('sendRawBytes throws when not started', () {
      expect(
        () => manager.sendRawBytes([0x01, 0x64]),
        throwsA(isA<StateError>()),
      );
    });

    test('parsedPackets exposes transport stream', () async {
      final controller = StreamController<BlePacket>();
      when(() => mockTransport.parsedPackets).thenAnswer((_) => controller.stream);
      when(() => mockTransport.open()).thenAnswer((_) async {});

      await manager.start();

      final futurePacket = manager.parsedPackets.first;
      controller.add(const BlePacket.heartRate(heartRate: 120));

      expect(await futurePacket, const BlePacket.heartRate(heartRate: 120));
      await controller.close();
    });

    test('stop closes transport and allows restart', () async {
      when(() => mockTransport.open()).thenAnswer((_) async {});
      when(() => mockTransport.close()).thenAnswer((_) async {});

      await manager.start();
      await manager.stop();
      await manager.start();

      verify(() => mockTransport.close()).called(1);
      verify(() => mockTransport.open()).called(2);
    });
  });

  group('BlePacketParserIsolate (real isolate)', () {
    late BlePacketParserIsolate realManager;

    tearDown(() async {
      await realManager.stop();
    });

    test('parses valid heart rate bytes off the main isolate', () async {
      realManager = BlePacketParserIsolate();
      await realManager.start();

      final packetFuture = realManager.parsedPackets.first;
      realManager.sendRawBytes([0x01, 0x64]);

      final packet = await packetFuture;
      expect(packet, const BlePacket.heartRate(heartRate: 100));
      expect(Isolate.current.debugName, isNot('bleIsolateWorkerEntry'));
    });

    test('parses valid power bytes off the main isolate', () async {
      realManager = BlePacketParserIsolate();
      await realManager.start();

      final packetFuture = realManager.parsedPackets.first;
      realManager.sendRawBytes([0x02, 0x64, 0x32]);

      final packet = await packetFuture;
      expect(
        packet,
        const BlePacket.cyclingPower(power: 100, cadence: 50),
      );
    });

    test('returns ErrorPacket for invalid frames without crashing', () async {
      realManager = BlePacketParserIsolate();
      await realManager.start();

      final packetFuture = realManager.parsedPackets.first;
      realManager.sendRawBytes([0xFF, 0x00]);

      final packet = await packetFuture;
      expect(packet, isA<ErrorPacket>());
    });

    test('returns ErrorPacket for empty bytes without crashing', () async {
      realManager = BlePacketParserIsolate();
      await realManager.start();

      final packetFuture = realManager.parsedPackets.first;
      realManager.sendRawBytes(<int>[]);

      final packet = await packetFuture;
      expect(packet, isA<ErrorPacket>());
    });

    test('handles multiple sequential packets', () async {
      realManager = BlePacketParserIsolate();
      await realManager.start();

      final packets = <BlePacket>[];
      final subscription = realManager.parsedPackets.listen(packets.add);

      realManager.sendRawBytes([0x01, 0x50]);
      realManager.sendRawBytes([0x03, 0x28]);
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(packets, [
        const BlePacket.heartRate(heartRate: 80),
        const BlePacket.cadence(cadence: 40),
      ]);

      await subscription.cancel();
    });
  });

  group('bleIsolateWorkerEntry', () {
    test('responds with parsed packets via SendPort/ReceivePort', () async {
      final mainReceivePort = ReceivePort();
      final isolate = await Isolate.spawn(
        bleIsolateWorkerEntry,
        mainReceivePort.sendPort,
      );

      final workerReady = Completer<SendPort>();
      final packetReady = Completer<BlePacket>();

      mainReceivePort.listen((message) {
        if (message is SendPort && !workerReady.isCompleted) {
          workerReady.complete(message);
          return;
        }
        if (message is BlePacket && !packetReady.isCompleted) {
          packetReady.complete(message);
        }
      });

      final workerSendPort = await workerReady.future;
      workerSendPort.send([0x01, 0x64]);

      final packet = await packetReady.future.timeout(const Duration(seconds: 2));
      expect(packet, const BlePacket.heartRate(heartRate: 100));

      workerSendPort.send(null);
      mainReceivePort.close();
      isolate.kill(priority: Isolate.immediate);
    });

    test('responds with ErrorPacket for invalid bytes', () async {
      final mainReceivePort = ReceivePort();
      final isolate = await Isolate.spawn(
        bleIsolateWorkerEntry,
        mainReceivePort.sendPort,
      );

      final workerReady = Completer<SendPort>();
      final packetReady = Completer<BlePacket>();

      mainReceivePort.listen((message) {
        if (message is SendPort && !workerReady.isCompleted) {
          workerReady.complete(message);
          return;
        }
        if (message is BlePacket && !packetReady.isCompleted) {
          packetReady.complete(message);
        }
      });

      final workerSendPort = await workerReady.future;
      workerSendPort.send([0xFF]);

      final packet = await packetReady.future.timeout(const Duration(seconds: 2));
      expect(packet, isA<ErrorPacket>());

      workerSendPort.send(null);
      mainReceivePort.close();
      isolate.kill(priority: Isolate.immediate);
    });
  });

  test('BleIsolateManager is implemented by BlePacketParserIsolate', () {
    expect(BlePacketParserIsolate(), isA<BleIsolateManager>());
  });
}
