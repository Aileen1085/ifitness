import 'package:exercise_diary/main.dart';
import 'package:exercise_diary/models.dart';
import 'package:exercise_diary/nutrition.dart';
import 'package:exercise_diary/repository.dart';
import 'package:exercise_diary/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fitness_flow_test.dart' show FakeReminders, MemoryRepository;

const _goal = NutritionSettings(
  goal: NutritionGoal(carbs: 220, protein: 110, fat: 70, energyTarget: 2000),
  profile: NutritionProfile(
    activity: ActivityLevel.light,
    measuredResting: 1400,
  ),
  includeExercise: true,
);

Workout _workout(
  String id,
  DateTime date, {
  double? calories,
  double? minutes,
  bool saved = true,
  Measure measure = Measure.reps,
  bool stretch = false,
}) {
  final movement = Exercise(
    id: id,
    name: '训练动作',
    measure: measure,
    isStretch: stretch,
  );
  return Workout(
    id,
    '实练',
    dayKey(date),
    date,
    [
      LoggedExercise('$id-item', Target(movement), [
        SetEntry('$id-set', done: true, amount: measure.isTimed ? 600 : 12),
      ]),
    ],
    savedAt: saved ? date : null,
    activeCalories: calories,
    strengthMinutes: minutes,
  );
}

void main() {
  test(
    'keeps dated goals across week boundaries and reads the legacy baseline',
    () async {
      final repository = MemoryRepository();
      await repository.put(
        Record(
          'nutrition',
          'daily',
          null,
          const NutritionSettings(
            goal: NutritionGoal(
              carbs: 230,
              protein: 100,
              fat: 65,
              energyTarget: 1980,
            ),
          ).toJson(),
        ),
      );
      var now = DateTime(2026, 11, 30, 18);
      final store = FitnessStore(repository, FakeReminders(), clock: () => now);
      await store.open();
      expect(store.nutritionDay('2026-11-29').target(Nutrient.energy), 1980);
      expect(store.nutritionSettings.includeExercise, isFalse);
      await store.saveNutrition(_goal);
      now = DateTime(2026, 12, 2, 18);
      await store.saveNutrition(NutritionSettings(profile: _goal.profile));
      final reopened = FitnessStore(
        repository,
        FakeReminders(),
        clock: () => now,
      );
      await reopened.open();
      final report = reopened.nutritionWeek(now);
      expect(report.map((day) => day.day), [
        '2026-11-30',
        '2026-12-01',
        '2026-12-02',
        '2026-12-03',
        '2026-12-04',
        '2026-12-05',
        '2026-12-06',
      ]);
      expect(report.first.target(Nutrient.energy), 2000);
      expect(report[1].target(Nutrient.protein), 110);
      expect(report[2].target(Nutrient.energy), isNull);
      expect(report[2].difference(Nutrient.energy), isNull);
      expect(reopened.nutritionDay('2026-11-29').target(Nutrient.energy), 1980);
    },
  );

  test(
    'syncs saved net activity, reports missing data and removes deleted sessions',
    () async {
      final date = DateTime(2026, 11, 30, 18);
      final day = dayKey(date);
      final store = FitnessStore(
        MemoryRepository(),
        FakeReminders(),
        clock: () => date,
      );
      await store.saveNutrition(_goal);
      await store.saveWeight(day, 70);
      await store.saveWeight('2026-12-01', 90);
      await store.saveFood(
        FoodEntry(
          'meal',
          day,
          0,
          '全天饮食',
          500,
          1800,
          carbs: 200,
          protein: 100,
          fat: 65,
        ),
      );

      await store.saveWorkout(_workout('strength', date, minutes: 40));
      await store.saveWorkout(
        _workout('manual', date, minutes: 60, calories: 120),
      );
      await store.saveWorkout(
        _workout('draft', date, calories: 900, saved: false),
      );
      final stretch = _workout(
        'stretch',
        date,
        measure: Measure.time,
        stretch: true,
      );
      await store.saveWorkout(stretch);
      final cardio = _workout('cardio', date, measure: Measure.cardio);
      await store.saveWorkout(cardio);

      final initial = store.nutritionDay(day);
      expect(
        initial.workouts.sessions['strength']?.calories,
        closeTo(122.5, .01),
      );
      expect(
        initial.workouts.sessions['stretch']?.calories,
        closeTo(15.925, .01),
      );
      expect(initial.workouts.calories, 258);
      expect(initial.workouts.incompleteCount, 1);
      expect(initial.target(Nutrient.energy), 2258);
      expect(initial.difference(Nutrient.energy), -458);
      expect(initial.difference(Nutrient.protein), -10);
      expect(initial.estimatedDeficit, isNull);

      cardio.activeCalories = 75;
      await store.saveWorkout(cardio);
      final updated = store.nutritionDay(day);
      expect(updated.workouts.calories, 333);
      expect(updated.estimatedDeficit, 633);
      expect(updated.target(Nutrient.protein), 110);

      await store.deleteWorkout('strength');
      expect(store.nutritionDay(day).target(Nutrient.energy), 2211);
      await store.saveNutrition(
        NutritionSettings(goal: _goal.goal, profile: _goal.profile),
      );
      final unlinked = store.nutritionDay(day);
      expect(unlinked.workouts.calories, 211);
      expect(unlinked.target(Nutrient.energy), 2000);
      expect(unlinked.estimatedDeficit, 300);

      await store.saveFood(FoodEntry('missing', day, 1, '热量未知', 100, null));
      expect(store.nutritionDay(day).estimatedDeficit, isNull);
    },
  );

  testWidgets(
    'opens a day from the weekly report, then syncs an edited workout',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 1040);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final date = DateTime(2026, 11, 30, 18);
      final day = dayKey(date);
      final repository = MemoryRepository();
      final store = FitnessStore(
        repository,
        FakeReminders(),
        clock: () => date,
      );
      await store.saveNutrition(_goal);
      await store.saveWorkout(_workout('session', date, calories: 250));
      await store.saveFood(
        FoodEntry(
          'meal',
          day,
          0,
          '鸡蛋早餐',
          150,
          350,
          carbs: 35,
          protein: 20,
          fat: 14,
        ),
      );
      await tester.pumpWidget(FitnessApp(store));
      await tester.pumpAndSettle();

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('饮食'));
      await tap(find.widgetWithText(TextButton, '周报'));
      expect(find.text('11月30日 – 12月6日'), findsOneWidget);
      expect(find.text('热量趋势'), findsOneWidget);
      final details = find.widgetWithText(TextButton, '每日明细');
      await tap(details);
      final ledger = find.byKey(ValueKey('nutrition-week-$day'));
      expect(
        find.descendant(of: ledger, matching: find.text('350')),
        findsOneWidget,
      );
      expect(find.text('−1900'), findsNothing);
      await tap(find.byKey(const ValueKey('week-difference-mode')));
      expect(
        find.descendant(of: ledger, matching: find.text('350')),
        findsNothing,
      );
      expect(find.text('−1900'), findsOneWidget);
      expect(find.text('−185'), findsOneWidget);
      expect(find.text('−90'), findsOneWidget);
      expect(find.text('−56'), findsOneWidget);
      await tester.tapAt(const Offset(8, 20));
      await tester.pumpAndSettle();
      final semantics = tester.ensureSemantics();
      try {
        for (final (nutrient, label, intake, target) in [
          ('carbs', '碳水', '碳水化合物摄入 35 g', '目标 220 g'),
          ('protein', '蛋白质', '蛋白质摄入 20 g', '目标 110 g'),
          ('fat', '脂肪', '脂肪摄入 14 g', '目标 70 g'),
        ]) {
          await tap(find.byKey(ValueKey('week-metric-$nutrient')));
          expect(find.text('${label}趋势'), findsOneWidget);
          expect(
            find.bySemanticsLabel(RegExp('$intake.*$target')),
            findsOneWidget,
          );
        }
      } finally {
        semantics.dispose();
      }
      expect(
        tester
            .widget<InkWell>(
              find.byKey(const ValueKey('nutrition-trend-2026-12-01')),
            )
            .onTap,
        isNull,
      );
      await tap(find.byTooltip('上一周'));
      expect(find.text('11月23日 – 11月29日'), findsOneWidget);
      await tap(find.byTooltip('下一周'));
      final chartDay = find.byKey(ValueKey('nutrition-trend-$day'));
      await tap(find.descendant(of: chartDay, matching: find.text('30')));

      expect(find.text('饮食记录'), findsOneWidget);
      expect(find.textContaining('预计全日缺口 2000 千卡'), findsOneWidget);
      await tap(find.text('热量收支'));
      expect(find.text('训练日报'), findsOneWidget);
      await tap(find.byTooltip('编辑记录'));
      await tester.enterText(
        find.byKey(const ValueKey('workout-energy')),
        '300',
      );
      await tap(find.byKey(const ValueKey('save-workout')));
      expect(find.text('活动消耗约 300 千卡'), findsOneWidget);
      await tap(find.byType(BackButton));
      expect(find.textContaining('预计全日缺口 2050 千卡'), findsOneWidget);
      expect(find.text('目标 2300 千卡'), findsOneWidget);
      await tap(find.byType(BackButton));
      expect(find.text('饮食周报'), findsOneWidget);
      await tap(find.byKey(ValueKey('week-strip-$day')));
      expect(find.text('饮食记录'), findsOneWidget);
      await tap(find.byType(BackButton));
      await tap(details);
      expect(find.text('−1950'), findsOneWidget);
      await tap(find.byKey(ValueKey('nutrition-week-$day')));
      expect(find.text('饮食记录'), findsOneWidget);

      final reopened = FitnessStore(
        repository,
        FakeReminders(),
        clock: () => date,
      );
      await reopened.open();
      expect(reopened.workouts.single.activeCalories, 300);
      expect(reopened.nutritionDay(day).difference(Nutrient.energy), -1950);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
