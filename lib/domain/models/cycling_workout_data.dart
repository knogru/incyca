import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:incyca/domain/models/cycling_metrics.dart';
import 'package:incyca/domain/models/workout_state.dart';

part 'cycling_workout_data.freezed.dart';

@freezed
class CyclingWorkoutData with _$CyclingWorkoutData {
  const factory CyclingWorkoutData({
    required CyclingMetrics? metrics,
    required WorkoutState workout,
  }) = _CyclingWorkoutData;

  factory CyclingWorkoutData.initial() => CyclingWorkoutData(
        metrics: null,
        workout: WorkoutState.initial(),
      );
}
