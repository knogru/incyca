import 'package:flutter_test/flutter_test.dart';
import 'package:incyca/domain/models/cycling_metrics.dart';

void main() {
  test('CyclingMetrics should store values correctly', () {
    final now = DateTime.now();
    final metrics = CyclingMetrics(
      power: 200,
      cadence: 90,
      heartRate: 140,
      timestamp: now,
    );

    expect(metrics.power, 200);
    expect(metrics.cadence, 90);
    expect(metrics.heartRate, 140);
    expect(metrics.timestamp, now);
  });
}
