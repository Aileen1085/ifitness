import 'dart:math';

import 'package:flutter/foundation.dart';

import 'catalog.dart';
import 'models.dart';
import 'nutrition.dart';
import 'reminders.dart';
import 'repository.dart';
import 'workout_energy.dart';

class FitnessStore extends ChangeNotifier {
  FitnessStore(this.repository, this.reminders, {DateTime Function()? clock})
    : now = clock ?? DateTime.now;
  final Repository repository;
  final ReminderService reminders;
  final DateTime Function() now;
  final _random = Random.secure();
  final _starting = <String, Future<Workout>>{};
  final _mealCopies = <(String, int), Future<void>>{};
  final custom = <Exercise>[];
  final plans = <Plan>[];
  final changes = <ScheduleChange>[];
  final workouts = <Workout>[];
  final water = <WaterEntry>[];
  final weights = <WeightEntry>[];
  final food = <FoodEntry>[];
  ReminderSettings settings = const ReminderSettings();
  NutritionTargetHistory _nutritionHistory = const NutritionTargetHistory();
  NutritionSettings get nutritionSettings => _nutritionHistory.on(today);
  Future<void> _pendingNutrition = Future.value();
  ReminderState reminderState = (
    allowed: null,
    scheduledUntil: null,
    failed: false,
  );
  Future<void> _pendingReminders = Future.value();
  String get today => dayKey(now());
  String newId() =>
      '${now().microsecondsSinceEpoch}-${_random.nextInt(1 << 31)}';

  Future<void> open() async {
    for (final record in await repository.read()) {
      final j = record.data;
      switch (record.kind) {
        case 'exercise':
          custom.add(Exercise.fromJson(j));
        case 'plan':
          plans.add(Plan.fromJson(j));
        case 'change':
          changes.add(ScheduleChange.fromJson(j));
        case 'workout':
          workouts.add(Workout.fromJson(j));
        case 'water':
          water.add(WaterEntry.fromJson(j));
        case 'weight':
          weights.add(WeightEntry.fromJson(j));
        case 'food':
          food.add(FoodEntry.fromJson(j));
        case 'settings':
          settings = ReminderSettings.fromJson(j);
        case 'nutrition':
          _nutritionHistory = NutritionTargetHistory.fromJson(j);
      }
    }
    notifyListeners();
  }

  List<Exercise> get exercises => [...builtInExercises, ...custom];
  List<Workout> get drafts =>
      workouts.where((w) => w.savedAt == null).toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
  Set<String> get trainedDays => workouts
      .where((w) => w.savedAt != null && w.hasResults)
      .map((w) => w.day)
      .toSet();
  DayReport report(String day) => DayReport(day, workouts);
  Iterable<Workout> get saved =>
      workouts.where((w) => w.savedAt != null && w.hasResults);
  int weekCount(String day) {
    final start = startOfWeek(DateTime.parse(day));
    final monday = dayKey(start);
    final sunday = dayKey(offsetDay(start, 6));
    return saved
        .where(
          (w) => w.day.compareTo(monday) >= 0 && w.day.compareTo(sunday) <= 0,
        )
        .length;
  }

  List<ScheduledPlan> schedule(String day) {
    final weekday = DateTime.parse(day).weekday;
    final result = <ScheduledPlan>[];
    final changed = {for (final c in changes) c.id: c};
    for (final plan in plans) {
      final slot = '${plan.id}/$day';
      if (plan.days.contains(weekday) && !changed.containsKey(slot)) {
        result.add(ScheduledPlan(plan, day, slot));
      }
      for (final change in changes.where(
        (c) => c.planId == plan.id && c.movedDay == day,
      )) {
        result.add(ScheduledPlan(plan, day, change.id));
      }
    }
    return result;
  }

  bool isComplete(String slot) => saved.any((w) => w.slot == slot);
  Future<void> move(ScheduledPlan session, String? newDay) async {
    final existing = changes.where((c) => c.id == session.slot).firstOrNull;
    final original = existing?.originalDay ?? session.day;
    if (newDay == original) {
      await repository.remove('change', session.slot);
      changes.removeWhere((c) => c.id == session.slot);
      notifyListeners();
      return;
    }
    final change = ScheduleChange(
      session.slot,
      session.plan.id,
      original,
      newDay,
    );
    await _put('change', change.id, null, change.toJson());
    changes.removeWhere((c) => c.id == change.id);
    changes.add(change);
    notifyListeners();
  }

  Future<void> saveExercise(Exercise value) async {
    await _put('exercise', value.id, null, value.toJson());
    custom.removeWhere((v) => v.id == value.id);
    custom.add(value);
    notifyListeners();
  }

  Future<void> savePlan(Plan value) async {
    await _put('plan', value.id, null, value.toJson());
    final index = plans.indexWhere((v) => v.id == value.id);
    if (index < 0) {
      plans.add(value);
    } else {
      plans[index] = value;
    }
    notifyListeners();
  }

  Future<void> deletePlan(String id) async {
    await repository.remove('plan', id);
    plans.removeWhere((v) => v.id == id);
    notifyListeners();
  }

  LoggedExercise addTarget(Target target) => LoggedExercise(newId(), target, [
    for (var i = 0; i < target.sets; i++)
      SetEntry(
        newId(),
        load: target.load,
        amount: target.amount,
        distance: target.distance,
        grip: target.exercise.supportsGrip ? target.plannedGrip : null,
      ),
  ]);

  Future<Workout> start({
    Plan? plan,
    ScheduledPlan? session,
    String? day,
  }) async {
    if (session != null) {
      final pending = _starting[session.slot];
      if (pending != null) return (await pending).copy();
      final existing = workouts
          .where((w) => w.slot == session.slot)
          .firstOrNull;
      if (existing != null) return existing.copy();
    }
    final template = session?.plan ?? plan;
    final workout = Workout(
      newId(),
      template?.name ?? '自由训练',
      session?.day ?? day ?? today,
      now(),
      (template?.targets ?? []).map(addTarget).toList(),
      slot: session?.slot,
    );
    final write = saveWorkout(workout).then((_) => workout);
    if (session == null) return write;
    _starting[session.slot] = write;
    try {
      return await write;
    } finally {
      _starting.remove(session.slot);
    }
  }

  Future<void> saveWorkout(Workout value) async {
    final snapshot = value.copy();
    await _put('workout', snapshot.id, snapshot.day, snapshot.toJson());
    workouts.removeWhere((w) => w.id == snapshot.id);
    workouts.add(snapshot);
    notifyListeners();
  }

  Future<void> deleteWorkout(String id) async {
    await repository.remove('workout', id);
    workouts.removeWhere((w) => w.id == id);
    notifyListeners();
  }

  List<SetEntry> lastSets(
    Exercise exercise,
    Workout current, {
    OverhandPulldownGrip? grip,
  }) =>
      exerciseHistory(
        exercise,
        grip: grip,
        before: current,
      ).firstOrNull?.sets ??
      const [];

  Iterable<({Workout workout, List<SetEntry> sets})> exerciseHistory(
    Exercise exercise, {
    OverhandPulldownGrip? grip,
    Workout? before,
  }) sync* {
    final candidates =
        saved
            .where(
              (w) =>
                  before == null ||
                  w.id != before.id &&
                      (w.day.compareTo(before.day) < 0 ||
                          w.day == before.day &&
                              w.startedAt.isBefore(before.startedAt)),
            )
            .toList()
          ..sort((a, b) {
            final days = b.day.compareTo(a.day);
            return days == 0 ? b.startedAt.compareTo(a.startedAt) : days;
          });
    for (final workout in candidates) {
      final sets = workout.exercises
          .where(
            (e) =>
                e.exercise.id == exercise.id &&
                e.exercise.measure == exercise.measure,
          )
          .expand((e) => e.completed)
          .where((set) => !exercise.supportsGrip || set.grip == grip)
          .toList();
      if (sets.isNotEmpty) yield (workout: workout, sets: sets);
    }
  }

  int waterTotal(String day) => water
      .where((w) => w.day == day)
      .fold(0, (total, item) => total + item.amount);

  Future<WaterEntry> addWater(String day, int amount) async {
    final entry = WaterEntry(newId(), day, amount);
    await _put('water', entry.id, day, entry.toJson());
    water.add(entry);
    notifyListeners();
    if (day == today) await reconcile();
    return entry;
  }

  Future<void> deleteWater(WaterEntry entry) async {
    await repository.remove('water', entry.id);
    water.removeWhere((w) => w.id == entry.id);
    notifyListeners();
    if (entry.day == today) await reconcile();
  }

  Future<void> saveSettings(ReminderSettings value) async {
    if (value.enabled && (!settings.enabled || reminderState.allowed != true)) {
      try {
        await reminders.request();
      } catch (_) {
        // A denied or unavailable permission still allows tracking and changing settings.
      }
    }
    await _put('settings', 'water', null, value.toJson());
    settings = value;
    notifyListeners();
    await reconcile();
  }

  Future<void> reconcile() {
    final operation = _pendingReminders.then((_) async {
      reminderState = await reminders.reconcile(settings, waterTotal(today));
      notifyListeners();
    });
    _pendingReminders = operation.then<void>((_) {}, onError: (Object _) {});
    return operation;
  }

  WeightEntry? weightFor(String day) {
    final entries = weights.where((w) => w.day == day).toList()
      ..sort((a, b) => b.at.compareTo(a.at));
    return entries.firstOrNull;
  }

  List<WeightEntry?> weightWeek(String day) {
    final date = DateTime.parse(day);
    return [
      for (var i = 6; i >= 0; i--)
        weightFor(dayKey(DateTime(date.year, date.month, date.day - i))),
    ];
  }

  Future<void> saveWeight(
    String day,
    double kg, {
    WeightEntry? existing,
  }) async {
    final entry = WeightEntry(
      existing?.id ?? newId(),
      day,
      kg,
      existing?.at ?? now(),
    );
    await _put('weight', entry.id, day, entry.toJson());
    weights.removeWhere((w) => w.id == entry.id);
    weights.add(entry);
    notifyListeners();
  }

  Future<void> deleteWeight(String id) async {
    await repository.remove('weight', id);
    weights.removeWhere((w) => w.id == id);
    notifyListeners();
  }

  DailyNutrition nutritionFor(String day) =>
      DailyNutrition(food.where((entry) => entry.day == day));

  WeightEntry? latestWeightOn(String day) {
    WeightEntry? latest;
    for (final entry in weights) {
      if (entry.day.compareTo(day) > 0) continue;
      if (latest == null ||
          entry.day.compareTo(latest.day) > 0 ||
          (entry.day == latest.day && entry.at.isAfter(latest.at))) {
        latest = entry;
      }
    }
    return latest;
  }

  DayWorkoutEnergy workoutEnergyFor(DayReport report) => DayWorkoutEnergy(
    report.sessions,
    latestWeightOn(report.day)?.kg ??
        _nutritionHistory.on(report.day).profile?.weight,
  );

  NutritionDay nutritionDay(String day) => NutritionDay(
    day,
    nutritionFor(day),
    _nutritionHistory.on(day),
    workoutEnergyFor(report(day)),
  );

  List<NutritionDay> nutritionWeek(DateTime date) {
    final monday = startOfWeek(date);
    return [
      for (var i = 0; i < 7; i++) nutritionDay(dayKey(offsetDay(monday, i))),
    ];
  }

  Future<void> saveNutrition(NutritionSettings next) {
    final day = today;
    final write = _pendingNutrition.then((_) async {
      final updated = _nutritionHistory.withChange(day, next);
      await _put('nutrition', 'daily', null, updated.toJson());
      _nutritionHistory = updated;
      notifyListeners();
    });
    _pendingNutrition = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }

  Future<void> saveFood(FoodEntry value) async {
    await _put('food', value.id, value.day, value.toJson());
    food.removeWhere((v) => v.id == value.id);
    food.add(value);
    notifyListeners();
  }

  Future<void> deleteFood(String id) async {
    await repository.remove('food', id);
    food.removeWhere((v) => v.id == id);
    notifyListeners();
  }

  Future<void> copyMeal(String day, int meal) {
    final destination = (day, meal);
    return _mealCopies.putIfAbsent(
      destination,
      () => _copyMeal(day, meal).whenComplete(() {
        _mealCopies.remove(destination);
      }),
    );
  }

  Future<void> _copyMeal(String day, int meal) async {
    final previous = dayKey(offsetDay(DateTime.parse(day), -1));
    final copies = [
      for (final entry in food)
        if (entry.day == previous && entry.meal == meal)
          FoodEntry(
            newId(),
            day,
            meal,
            entry.name,
            entry.amount,
            entry.calories,
            protein: entry.protein,
            carbs: entry.carbs,
            fat: entry.fat,
            unit: entry.unit,
            source: entry.source,
          ),
    ];
    if (copies.isEmpty) return;
    await repository.putAll([
      for (final entry in copies) Record('food', entry.id, day, entry.toJson()),
    ]);
    food.addAll(copies);
    notifyListeners();
  }

  Future<void> clear() async {
    await _pendingNutrition;
    await Future.wait([
      for (final copy in _mealCopies.values)
        copy.then<void>((_) {}, onError: (Object _) {}),
    ]);
    await repository.clear();
    custom.clear();
    plans.clear();
    changes.clear();
    workouts.clear();
    water.clear();
    weights.clear();
    food.clear();
    settings = const ReminderSettings();
    _nutritionHistory = const NutritionTargetHistory();
    notifyListeners();
    await reconcile();
  }

  Future<void> _put(String kind, String id, String? day, Json data) =>
      repository.put(Record(kind, id, day, data));
}
