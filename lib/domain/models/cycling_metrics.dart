import 'package:freezed_annotation/freezed_annotation.dart';

part 'cycling_metrics.freezed.dart';

@freezed
class CyclingMetrics with _$CyclingMetrics {
  const factory CyclingMetrics({
    required int power,
    required int cadence,
    required int heartRate,
    required DateTime timestamp,
  }) = _CyclingMetrics;
}
