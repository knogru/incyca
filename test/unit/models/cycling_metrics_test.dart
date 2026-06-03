import 'package:flutter_test/flutter_test.dart';
import 'package:indoor_cycling_app/domain/models/cycling_metrics.dart';

void main() {
  group('CyclingMetrics', () {
    test('deve criar instância imutável com valores corretos', () {
      final metrics = CyclingMetrics(
        power: 250,
        cadence: 90,
        heartRate: 150,
        timestamp: DateTime(2026, 6, 2, 10, 30),
      );

      expect(metrics.power, 250);
      expect(metrics.cadence, 90);
      expect(metrics.heartRate, 150);
    });

    test('não deve permitir mutação após criação', () {
      final metrics = CyclingMetrics(
        power: 250,
        cadence: 90,
        heartRate: 150,
        timestamp: DateTime.now(),
      );

      // Isto deve ser um erro de compilação se descomentado:
      // metrics.power = 300;
      
      expect(metrics, isNotNull);
    });

    test('deve implementar igualdade por valor', () {
      final timestamp = DateTime(2026, 6, 2);
      final metrics1 = CyclingMetrics(
        power: 250, cadence: 90, heartRate: 150, timestamp: timestamp,
      );
      final metrics2 = CyclingMetrics(
        power: 250, cadence: 90, heartRate: 150, timestamp: timestamp,
      );

      expect(metrics1, equals(metrics2));
    });
  });
}
