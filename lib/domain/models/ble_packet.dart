import 'package:freezed_annotation/freezed_annotation.dart';

part 'ble_packet.freezed.dart';

@freezed
sealed class BlePacket with _$BlePacket {
  const factory BlePacket.heartRate({required int heartRate}) = HeartRatePacket;
  const factory BlePacket.cyclingPower({required int power, required int cadence}) = CyclingPowerPacket;
  const factory BlePacket.cadence({required int cadence}) = CadencePacket;
  const factory BlePacket.error({required String message}) = ErrorPacket;

  factory BlePacket.fromBytes(List<int> bytes) {
    if (bytes.isEmpty) {
      return const BlePacket.error(message: 'Empty bytes');
    }

    final header = bytes[0];
    switch (header) {
      case 0x01:
        if (bytes.length < 2) return const BlePacket.error(message: 'Invalid HR packet length');
        return BlePacket.heartRate(heartRate: bytes[1]);
      case 0x02:
        if (bytes.length < 3) return const BlePacket.error(message: 'Invalid Power packet length');
        return BlePacket.cyclingPower(power: bytes[1], cadence: bytes[2]);
      case 0x03:
        if (bytes.length < 2) return const BlePacket.error(message: 'Invalid Cadence packet length');
        return BlePacket.cadence(cadence: bytes[1]);
      default:
        return BlePacket.error(message: 'Unknown packet header: $header');
    }
  }
}
