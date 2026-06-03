import 'package:flutter_test/flutter_test.dart';
import 'package:incyca/domain/models/ble_packet.dart';

void main() {
  group('BlePacket.fromBytes', () {
    test('should return HeartRatePacket when bytes start with 0x01', () {
      final bytes = [0x01, 0x64]; // 0x64 = 100
      final packet = BlePacket.fromBytes(bytes);
      expect(packet, isA<HeartRatePacket>());
      expect((packet as HeartRatePacket).heartRate, 100);
    });

    test('should return CyclingPowerPacket when bytes start with 0x02', () {
      final bytes = [0x02, 0x64, 0x32]; // 100W, 50 rpm
      final packet = BlePacket.fromBytes(bytes);
      expect(packet, isA<CyclingPowerPacket>());
      expect((packet as CyclingPowerPacket).power, 100);
      expect((packet as CyclingPowerPacket).cadence, 50);
    });

    test('should return CadencePacket when bytes start with 0x03', () {
      final bytes = [0x03, 0x32]; // 50 rpm
      final packet = BlePacket.fromBytes(bytes);
      expect(packet, isA<CadencePacket>());
      expect((packet as CadencePacket).cadence, 50);
    });

    test('should return ErrorPacket for unknown header', () {
      final bytes = [0xFF, 0x00];
      final packet = BlePacket.fromBytes(bytes);
      expect(packet, isA<ErrorPacket>());
    });

    test('should return ErrorPacket for empty bytes', () {
      final bytes = <int>[];
      final packet = BlePacket.fromBytes(bytes);
      expect(packet, isA<ErrorPacket>());
    });
  });
}
