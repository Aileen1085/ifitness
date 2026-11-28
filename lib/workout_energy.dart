import 'models.dart';

class WorkoutEnergy {
  const WorkoutEnergy({this.calories, required this.incomplete});

  factory WorkoutEnergy.forSession(Workout workout, double? kg) {
    final measured = workout.activeCalories;
    if (measured != null && measured.isFinite && measured >= 0) {
      return WorkoutEnergy(calories: measured, incomplete: false);
    }

    var hasStrength = false;
    var hasCardio = false;
    var stretchSeconds = 0;
    for (final item in workout.exercises) {
      if (item.completed.isEmpty) continue;
      if (item.exercise.isStretch && item.exercise.measure.isTimed) {
        for (final set in item.completed) {
          stretchSeconds += set.amount!;
        }
      } else if (item.exercise.measure == Measure.cardio) {
        hasCardio = true;
      } else {
        hasStrength = true;
      }
    }

    final minutes = workout.strengthMinutes;
    final strengthTimed =
        hasStrength && minutes != null && minutes.isFinite && minutes > 0;
    if (kg == null ||
        !kg.isFinite ||
        kg <= 0 ||
        (!strengthTimed && stretchSeconds == 0)) {
      return const WorkoutEnergy(incomplete: true);
    }

    // Compendium METs: general multi-exercise lifting (3.5), mild stretching (2.3).
    // Subtract 1 MET for resting expenditure already counted in the baseline.
    final metMinutes =
        (strengthTimed ? (3.5 - 1) * minutes : 0) +
        (2.3 - 1) * stretchSeconds / 60;
    final kcal = metMinutes * 3.5 * kg / 200;
    if (!kcal.isFinite) return const WorkoutEnergy(incomplete: true);
    return WorkoutEnergy(
      calories: kcal,
      incomplete: hasCardio || (hasStrength && !strengthTimed),
    );
  }

  final double? calories;
  final bool incomplete;
}

class DayWorkoutEnergy {
  DayWorkoutEnergy(Iterable<Workout> sessions, double? kg)
    : sessions = {
        for (final session in sessions)
          session.id: WorkoutEnergy.forSession(session, kg),
      };

  final Map<String, WorkoutEnergy> sessions;

  int get incompleteCount =>
      sessions.values.where((session) => session.incomplete).length;

  double? get calories {
    final known = sessions.values
        .map((session) => session.calories)
        .whereType<double>();
    if (known.isEmpty) return null;
    final total = known.fold(0.0, (sum, value) => sum + value);
    return total.isFinite ? total.roundToDouble() : null;
  }
}
