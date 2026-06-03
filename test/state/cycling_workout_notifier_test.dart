import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incyca/domain/models/ble_packet.dart';
import 'package:incyca/domain/models/cycling_workout_data.dart';
import 'package:incyca/domain/models/workout_state.dart';
import 'package:incyca/domain/repositories/ble_data_source.dart';
import 'package:incyca/state/cycling_workout_notifier.dart';
import 'package:mocktail/mocktail.dart';

class MockBleDataSource extends Mock implements BleDataSource {}

void main() {
  late MockBleDataSource mockBleDataSource;
  late StreamController<BlePacket> packetController;
  late CyclingWorkoutNotifier notifier;

  final fixedNow = DateTime(2026, 6, 3, 12, 0, 0);

  setUp(() {
    mockBleDataSource = MockBleDataSource();
    packetController = StreamController<BlePacket>.broadcast();

    when(() => mockBleDataSource.packetStream)
        .thenAnswer((_) => packetController.stream);
    when(() => mockBleDataSource.startListening()).thenAnswer((_) async {});
    when(() => mockBleDataSource.stopListening()).thenAnswer((_) async {});

    notifier = CyclingWorkoutNotifier(
      mockBleDataSource,
      now: () => fixedNow,
    );
  });

  tearDown(() async {
    await notifier.stopWorkout();
    await packetController.close();
  });

  group('CyclingWorkoutNotifier', () {
    test('initial state is idle data with no metrics', () {
      final state = notifier.state;

      expect(state, isA<AsyncData<CyclingWorkoutData>>());
      expect(state.value!.metrics, isNull);
      expect(state.value!.workout, WorkoutState.initial());
    });

    test('startWorkout transitions through loading to active workout', () async {
      final states = <AsyncValue<CyclingWorkoutData>>[];
      notifier.addListener(states.add);

      await notifier.startWorkout();

      expect(states.any((s) => s is AsyncLoading<CyclingWorkoutData>), isTrue);
      expect(states.last, isA<AsyncData<CyclingWorkoutData>>());
      expect(states.last.value!.workout.isActive, isTrue);
      expect(states.last.value!.workout.startTime, fixedNow);
      verify(() => mockBleDataSource.startListening()).called(1);
    });

    test('startWorkout sets error when startListening fails', () async {
      when(() => mockBleDataSource.startListening())
          .thenThrow(Exception('BLE unavailable'));

      await notifier.startWorkout();

      expect(notifier.state, isA<AsyncError<CyclingWorkoutData>>());
    });

    test('heart rate packet updates metrics without parsing bytes', () async {
      await notifier.startWorkout();

      packetController.add(const BlePacket.heartRate(heartRate: 145));
      await Future<void>.delayed(Duration.zero);

      final metrics = notifier.state.value!.metrics!;
      expect(metrics.heartRate, 145);
      expect(metrics.power, 0);
      expect(metrics.cadence, 0);
      expect(metrics.timestamp, fixedNow);
    });

    test('cycling power packet updates metrics and workout aggregates', () async {
      await notifier.startWorkout();

      packetController.add(const BlePacket.cyclingPower(power: 200, cadence: 90));
      await Future<void>.delayed(Duration.zero);

      final data = notifier.state.value!;
      expect(data.metrics!.power, 200);
      expect(data.metrics!.cadence, 90);
      expect(data.workout.maxPower, 200);
      expect(data.workout.avgPower, 200.0);
    });

    test('cadence packet updates cadence while preserving other metrics', () async {
      await notifier.startWorkout();

      packetController.add(const BlePacket.cyclingPower(power: 150, cadence: 80));
      packetController.add(const BlePacket.cadence(cadence: 85));
      await Future<void>.delayed(Duration.zero);

      final metrics = notifier.state.value!.metrics!;
      expect(metrics.power, 150);
      expect(metrics.cadence, 85);
    });

    test('multiple power samples update running average and max power', () async {
      await notifier.startWorkout();

      packetController.add(const BlePacket.cyclingPower(power: 100, cadence: 80));
      packetController.add(const BlePacket.cyclingPower(power: 200, cadence: 85));
      await Future<void>.delayed(Duration.zero);

      final workout = notifier.state.value!.workout;
      expect(workout.maxPower, 200);
      expect(workout.avgPower, 150.0);
    });

    test('error packets are ignored without changing state to error', () async {
      await notifier.startWorkout();

      packetController.add(const BlePacket.cyclingPower(power: 180, cadence: 75));
      packetController.add(const BlePacket.error(message: 'Invalid frame'));
      await Future<void>.delayed(Duration.zero);

      expect(notifier.state, isA<AsyncData<CyclingWorkoutData>>());
      expect(notifier.state.value!.metrics!.power, 180);
    });

    test('stream error surfaces as AsyncValue.error', () async {
      await notifier.startWorkout();

      packetController.addError(Exception('Connection lost'));
      await Future<void>.delayed(Duration.zero);

      expect(notifier.state, isA<AsyncError<CyclingWorkoutData>>());
    });

    test('stopWorkout deactivates workout and stops listening', () async {
      await notifier.startWorkout();
      await notifier.stopWorkout();

      expect(notifier.state.value!.workout.isActive, isFalse);
      verify(() => mockBleDataSource.stopListening()).called(1);
    });

    test('depends on pre-parsed BlePacket stream from BleDataSource mock', () async {
      await notifier.startWorkout();

      packetController.add(const BlePacket.cyclingPower(power: 250, cadence: 95));
      await Future<void>.delayed(Duration.zero);

      expect(notifier.state.value!.metrics!.power, 250);
      verify(() => mockBleDataSource.packetStream).called(1);
    });
  });
}
