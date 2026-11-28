import 'dart:math' as math;

import 'models.dart';
import 'workout_energy.dart';

enum Nutrient {
  energy('热量', '千卡'),
  carbs('碳水化合物', 'g'),
  protein('蛋白质', 'g'),
  fat('脂肪', 'g'),
  fiber('膳食纤维', 'g'),
  sugars('糖', 'g'),
  saturatedFat('饱和脂肪', 'g'),
  sodium('钠', 'mg'),
  calcium('钙', 'mg'),
  iron('铁', 'mg'),
  potassium('钾', 'mg'),
  vitaminC('维生素 C', 'mg');

  const Nutrient(this.label, this.unit);
  final String label, unit;

  String format(double? value) =>
      value == null ? '—' : '${number(value)} $unit';

  double? intake(FoodEntry food) => switch (this) {
    energy => food.calories,
    carbs => food.carbs,
    protein => food.protein,
    fat => food.fat,
    _ => null,
  };
}

const dailyNutrients = [
  Nutrient.energy,
  Nutrient.carbs,
  Nutrient.protein,
  Nutrient.fat,
];
const macroNutrients = [Nutrient.carbs, Nutrient.protein, Nutrient.fat];

class DailyNutrition {
  DailyNutrition(Iterable<FoodEntry> entries) {
    for (final entry in entries) {
      count++;
      for (final nutrient in dailyNutrients) {
        final intake = nutrient.intake(entry);
        if (intake == null) continue;
        _amounts.update(
          nutrient,
          (sum) => sum + intake,
          ifAbsent: () => intake,
        );
        _recorded.update(nutrient, (number) => number + 1, ifAbsent: () => 1);
      }
    }
  }

  int count = 0;
  final _amounts = <Nutrient, double>{};
  final _recorded = <Nutrient, int>{};

  double? amount(Nutrient nutrient) => _amounts[nutrient];
  int missing(Nutrient nutrient) => count - (_recorded[nutrient] ?? 0);
}

class NutritionGoal {
  const NutritionGoal({
    required this.carbs,
    required this.protein,
    required this.fat,
    this.energyTarget,
  });

  factory NutritionGoal.fromJson(Json data) => NutritionGoal(
    carbs: (data['carbs'] as num).toDouble(),
    protein: (data['protein'] as num).toDouble(),
    fat: (data['fat'] as num).toDouble(),
    energyTarget: (data['energyTarget'] as num?)?.toDouble(),
  );

  final double carbs, protein, fat;
  final double? energyTarget;
  double get macroCalories => carbs * 4 + protein * 4 + fat * 9;
  double get calories => energyTarget ?? macroCalories;

  double? amount(Nutrient nutrient) => switch (nutrient) {
    Nutrient.energy => calories,
    Nutrient.carbs => carbs,
    Nutrient.protein => protein,
    Nutrient.fat => fat,
    _ => null,
  };

  Json toJson() => {
    'carbs': carbs,
    'protein': protein,
    'fat': fat,
    if (energyTarget != null) 'energyTarget': energyTarget,
  };
}

enum NutritionIntent {
  fatLoss('减脂', .45, .25, .30),
  maintenance('维持体重', .50, .20, .30),
  muscleGain('增肌', .50, .25, .25);

  const NutritionIntent(this.label, this.carbs, this.protein, this.fat);
  final String label;
  final double carbs, protein, fat;
}

enum ActivityLevel {
  light('以久坐或轻体力活动为主', 1.5),
  moderate('日常活动量中等', 1.8),
  high('规律从事高强度体力活动', 2.1);

  const ActivityLevel(this.label, this.factor);
  final String label;
  final double factor;
}

enum MetabolicSex {
  female('女性公式', -161),
  male('男性公式', 5);

  const MetabolicSex(this.label, this.adjustment);
  final String label;
  final int adjustment;
}

class NutritionProfile {
  const NutritionProfile({
    required this.activity,
    this.measuredResting,
    this.height,
    this.weight,
    this.age,
    this.sex,
  });

  factory NutritionProfile.fromJson(Json data) => NutritionProfile(
    activity: ActivityLevel.values.byName(data['activity'] as String),
    measuredResting: (data['resting'] as num?)?.toDouble(),
    height: (data['height'] as num?)?.toDouble(),
    weight: (data['weight'] as num?)?.toDouble(),
    age: data['age'] as int?,
    sex: MetabolicSex.values.asNameMap()[data['sex']],
  );

  final ActivityLevel activity;
  final double? measuredResting, height, weight;
  final int? age;
  final MetabolicSex? sex;

  double? get restingCalories {
    if (measuredResting == null &&
        (weight == null ||
            weight! <= 0 ||
            height == null ||
            height! <= 0 ||
            age == null ||
            age! < 19 ||
            age! > 78 ||
            sex == null)) {
      return null;
    }
    final resting =
        measuredResting ??
        (10 * weight! + 6.25 * height! - 5 * age! + sex!.adjustment);
    return resting > 0 && (resting * activity.factor * 10).isFinite
        ? resting
        : null;
  }

  double? get maintenanceCalories {
    final resting = restingCalories;
    return resting == null ? null : resting * activity.factor;
  }

  NutritionEstimate? estimate([
    NutritionIntent intent = NutritionIntent.maintenance,
  ]) {
    final resting = restingCalories;
    if (resting == null) return null;
    final maintenance = resting * activity.factor;

    const minimumEstimate = 1200.0;
    if (intent == NutritionIntent.fatLoss && height != null && weight != null) {
      final meters = height! / 100;
      if (weight! / (meters * meters) < 18.5) return null;
    }
    final target = switch (intent) {
      NutritionIntent.fatLoss => math.max(
        math.max(resting, minimumEstimate),
        maintenance - math.min(maintenance * .10, 500),
      ),
      NutritionIntent.maintenance => maintenance,
      NutritionIntent.muscleGain => maintenance * 1.05,
    };
    if (!(target * 10).isFinite ||
        target < minimumEstimate ||
        (intent == NutritionIntent.fatLoss && target >= maintenance)) {
      return null;
    }
    double grams(double share, int perGram) =>
        (target * share / perGram * 10).round() / 10;
    return NutritionEstimate(
      resting,
      maintenance,
      NutritionGoal(
        carbs: grams(intent.carbs, 4),
        protein: grams(intent.protein, 4),
        fat: grams(intent.fat, 9),
      ),
    );
  }

  Json toJson() => {
    'activity': activity.name,
    if (measuredResting != null) 'resting': measuredResting,
    if (height != null) 'height': height,
    if (weight != null) 'weight': weight,
    if (age != null) 'age': age,
    if (sex != null) 'sex': sex!.name,
  };
}

class NutritionEstimate {
  const NutritionEstimate(this.resting, this.maintenance, this.goal);

  final double resting, maintenance;
  final NutritionGoal goal;
}

class NutritionSettings {
  const NutritionSettings({
    this.goal,
    this.profile,
    this.intent,
    this.includeExercise = false,
  });

  factory NutritionSettings.fromJson(Json data) => NutritionSettings(
    goal: data['goal'] == null
        ? null
        : NutritionGoal.fromJson(data['goal'] as Json),
    profile: data['profile'] == null
        ? null
        : NutritionProfile.fromJson(data['profile'] as Json),
    intent: NutritionIntent.values.asNameMap()[data['intent']],
    includeExercise: data['includeExercise'] == true,
  );

  final NutritionGoal? goal;
  final NutritionProfile? profile;
  final NutritionIntent? intent;
  final bool includeExercise;

  Json toJson() => {
    if (goal != null) 'goal': goal!.toJson(),
    if (profile != null) 'profile': profile!.toJson(),
    if (intent != null) 'intent': intent!.name,
    if (includeExercise) 'includeExercise': true,
  };
}

class NutritionDay {
  const NutritionDay(this.day, this.intake, this.settings, this.workouts);

  final String day;
  final DailyNutrition intake;
  final NutritionSettings settings;
  final DayWorkoutEnergy workouts;

  double get creditedExercise =>
      settings.includeExercise ? workouts.calories ?? 0 : 0;

  double? target(Nutrient nutrient) {
    final goal = settings.goal?.amount(nutrient);
    if (nutrient != Nutrient.energy || goal == null) return goal;
    return (settings.goal!.energyTarget ?? goal.roundToDouble()) +
        creditedExercise;
  }

  // Positive means more energy spent than recorded. Missing entries can move it either way.
  double? get estimatedDeficit {
    final base = settings.profile?.maintenanceCalories;
    final eaten = intake.amount(Nutrient.energy);
    if (base == null ||
        eaten == null ||
        !eaten.isFinite ||
        intake.missing(Nutrient.energy) > 0 ||
        (settings.includeExercise && workouts.incompleteCount > 0)) {
      return null;
    }
    final balance = base + creditedExercise - eaten;
    return balance.isFinite ? balance : null;
  }

  double? difference(Nutrient nutrient) {
    final eaten = intake.amount(nutrient);
    final goal = target(nutrient);
    if (eaten == null || goal == null) return null;
    return eaten - goal;
  }
}

class NutritionTargetHistory {
  const NutritionTargetHistory({
    this.baseline = const NutritionSettings(),
    this.changes = const {},
  });

  factory NutritionTargetHistory.fromJson(Json data) {
    final changes = data['changes'] as Json?;
    return NutritionTargetHistory(
      baseline: NutritionSettings.fromJson(data),
      changes: {
        if (changes != null)
          for (final entry in changes.entries)
            entry.key: NutritionSettings.fromJson(entry.value as Json),
      },
    );
  }

  // Legacy settings have no date. For older records they are the only known baseline.
  final NutritionSettings baseline;
  final Map<String, NutritionSettings> changes;

  NutritionSettings on(String day) {
    String? latest;
    var result = baseline;
    for (final entry in changes.entries) {
      if (entry.key.compareTo(day) <= 0 &&
          (latest == null || entry.key.compareTo(latest) > 0)) {
        latest = entry.key;
        result = entry.value;
      }
    }
    return result;
  }

  NutritionTargetHistory withChange(String day, NutritionSettings value) =>
      NutritionTargetHistory(
        baseline: baseline,
        changes: {...changes, day: value},
      );

  Json toJson() => {
    ...baseline.toJson(),
    'changes': {
      for (final entry in changes.entries) entry.key: entry.value.toJson(),
    },
  };
}
