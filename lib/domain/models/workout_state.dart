import 'package:freezed_annotation/freezed_annotation.dart';

part 'workout_state.freezed.dart';

@freezed
class WorkoutState with _$WorkoutState {
  const factory WorkoutState({
    required Duration totalTime,
    required double avgPower,
    required int maxPower,
    required bool isActive,
    required DateTime? startTime,
  }) = _WorkoutState;

  factory WorkoutState.initial() => WorkoutState(
        totalTime: Duration.zero,
        avgPower: 0.0,
        maxPower: 0,
        isActive: false,
        startTime: null,
      );
}
