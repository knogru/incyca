import 'package:mocktail/mocktail.dart';

// Valores reutilizáveis para mocks
final List<int> validPowerPacketBytes = [0x0A, 0x00, 0x00, 0x00, 0xF0, 0x00];
final List<int> validHeartRatePacketBytes = [0x06, 0x3C, 0x00];
final List<int> invalidPacketBytes = [0xFF, 0xFF, 0xFF];

void registerFallbackValues() {
  registerFallbackValue(validPowerPacketBytes);
  registerFallbackValue(DateTime.now());
}
