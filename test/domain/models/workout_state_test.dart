import 'package:flutter_test/flutter_test.dart';
import 'package:incyca/domain/models/workout_state.dart';

void main() {
  test('WorkoutState.initial should return default values', () {
    final state = WorkoutState.initial();

    expect(state.totalTime, Duration.zero);
    expect(state.avgPower, 0.0);
    expect(state.maxPower, 0);
    expect(state.isActive, false);
    expect(state.startTime, isNull);
  });

  test('WorkoutState should store values correctly', () {
    final state = WorkoutState(
      totalTime: Duration(minutes: 10),
      avgPower: 150.5,
      maxPower: 300,
      isActive: true,
      startTime: DateTime.now(),
    );

    expect(state.totalTime, Duration(minutes: 10));
    expect(state.avgPower, 150.5);
    expect(state.maxPower, 300);
    expect(state.isActive, true);
    expect(state.startTime, isNotNull);
  });
}
