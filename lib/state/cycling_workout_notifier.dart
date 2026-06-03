import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:incyca/domain/models/ble_packet.dart';
import 'package:incyca/domain/models/cycling_metrics.dart';
import 'package:incyca/domain/models/cycling_workout_data.dart';
import 'package:incyca/domain/models/workout_state.dart';
import 'package:incyca/domain/repositories/ble_data_source.dart';

class CyclingWorkoutNotifier extends StateNotifier<AsyncValue<CyclingWorkoutData>> {
  CyclingWorkoutNotifier(
    this._bleDataSource, {
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now,
        super(AsyncValue.data(CyclingWorkoutData.initial()));

  final BleDataSource _bleDataSource;
  final DateTime Function() _now;

  StreamSubscription<BlePacket>? _packetSubscription;
  int _powerSampleCount = 0;

  Future<void> startWorkout() async {
    state = const AsyncValue.loading();

    try {
      await _bleDataSource.startListening();
      _powerSampleCount = 0;

      _packetSubscription = _bleDataSource.packetStream.listen(
        _onPacket,
        onError: (Object error, StackTrace stackTrace) {
          state = AsyncValue.error(error, stackTrace);
        },
      );

      state = AsyncValue.data(
        CyclingWorkoutData(
          metrics: null,
          workout: WorkoutState.initial().copyWith(
            isActive: true,
            startTime: _now(),
          ),
        ),
      );
    } catch (error, stackTrace) {
      state = AsyncValue.error(error, stackTrace);
    }
  }

  Future<void> stopWorkout() async {
    await _packetSubscription?.cancel();
    _packetSubscription = null;
    await _bleDataSource.stopListening();

    final current = state.valueOrNull;
    if (current != null) {
      state = AsyncValue.data(
        current.copyWith(
          workout: current.workout.copyWith(isActive: false),
        ),
      );
    }
  }

  void _onPacket(BlePacket packet) {
    final current = state.valueOrNull;
    if (current == null || !current.workout.isActive) return;

    switch (packet) {
      case ErrorPacket():
        return;
      case HeartRatePacket(:final heartRate):
        _emitMetricsUpdate(
          current,
          _mergeMetrics(current.metrics, heartRate: heartRate),
          current.workout,
        );
      case CyclingPowerPacket(:final power, :final cadence):
        _emitMetricsUpdate(
          current,
          _mergeMetrics(current.metrics, power: power, cadence: cadence),
          _updateWorkoutFromPower(current.workout, power),
        );
      case CadencePacket(:final cadence):
        _emitMetricsUpdate(
          current,
          _mergeMetrics(current.metrics, cadence: cadence),
          current.workout,
        );
    }
  }

  void _emitMetricsUpdate(
    CyclingWorkoutData current,
    CyclingMetrics metrics,
    WorkoutState workout,
  ) {
    state = AsyncValue.data(
      current.copyWith(metrics: metrics, workout: workout),
    );
  }

  CyclingMetrics _mergeMetrics(
    CyclingMetrics? current, {
    int? power,
    int? cadence,
    int? heartRate,
  }) {
    return CyclingMetrics(
      power: power ?? current?.power ?? 0,
      cadence: cadence ?? current?.cadence ?? 0,
      heartRate: heartRate ?? current?.heartRate ?? 0,
      timestamp: _now(),
    );
  }

  WorkoutState _updateWorkoutFromPower(WorkoutState workout, int power) {
    _powerSampleCount += 1;
    final newMaxPower = power > workout.maxPower ? power : workout.maxPower;
    final newAvgPower =
        ((workout.avgPower * (_powerSampleCount - 1)) + power) / _powerSampleCount;
    final startTime = workout.startTime;

    return workout.copyWith(
      maxPower: newMaxPower,
      avgPower: newAvgPower,
      totalTime: startTime != null ? _now().difference(startTime) : Duration.zero,
    );
  }

  @override
  void dispose() {
    unawaited(_packetSubscription?.cancel());
    super.dispose();
  }
}

final bleDataSourceProvider = Provider<BleDataSource>(
  (ref) => throw UnimplementedError('BleDataSource must be overridden'),
);

final cyclingWorkoutProvider =
    StateNotifierProvider<CyclingWorkoutNotifier, AsyncValue<CyclingWorkoutData>>(
  (ref) => CyclingWorkoutNotifier(ref.watch(bleDataSourceProvider)),
);
