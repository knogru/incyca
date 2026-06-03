import 'package:dartz/dartz.dart';
import 'package:incyca/domain/models/workout_state.dart';

abstract class SessionRepository {
  /// Saves a completed workout session to the backend.
  Future<Either<Failure, void>> saveWorkout(WorkoutState workout);

  /// Fetches the history of previous workouts.
  Future<Either<Failure, List<WorkoutState>>> fetchHistory();
}

class Failure {
  final String message;
  const Failure(this.message);

  @override
  String toString() => 'Failure($message)';
}
