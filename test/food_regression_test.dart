import 'dart:async';
import 'dart:convert';

import 'package:exercise_diary/food_views.dart';
import 'package:exercise_diary/models.dart';
import 'package:exercise_diary/nutrition.dart';
import 'package:exercise_diary/repository.dart';
import 'package:exercise_diary/store.dart';
import 'package:exercise_diary/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fitness_flow_test.dart' show FakeReminders, MemoryRepository, testTime;

class _MealRepository extends MemoryRepository {
  bool failSecondRecord = false;
  Completer<void>? releaseBatch;
  int batchAttempts = 0;

  @override
  Future<void> putAll(List<Record> values) async {
    if (values.length == 2) {
      batchAttempts++;
      if (failSecondRecord) {
        failSecondRecord = false;
        final second = values[1];
        await super.putAll([
          values[0],
          Record(second.kind, second.id, second.day, {'invalid': Object()}),
        ]);
        return;
      }
      final pending = releaseBatch;
      if (pending != null) await pending.future;
    }
    await super.putAll(values);
  }
}

void main() {
  test(
    'failed and overlapping meal copies never publish partial or repeated entries',
    () async {
      final repository = _MealRepository();
      final store = FitnessStore(repository, FakeReminders(), clock: testTime);
      final today = store.today;
      final yesterday = dayKey(offsetDay(testTime(), -1));
      await store.saveFood(
        FoodEntry('egg', yesterday, 0, '鸡蛋', 100, 142, protein: 13),
      );
      await store.saveFood(
        FoodEntry('bread', yesterday, 0, '面包', 100, 250, carbs: 47),
      );
      await store.saveFood(FoodEntry('milk', today, 0, '牛奶', 100, 60));

      var updates = 0;
      store.addListener(() => updates++);
      repository.failSecondRecord = true;
      await expectLater(
        store.copyMeal(today, 0),
        throwsA(isA<JsonUnsupportedObjectError>()),
      );
      expect(store.nutritionFor(today).amount(Nutrient.energy), 60);
      expect(
        (await repository.read())
            .where((record) => record.day == today)
            .map((record) => record.id),
        ['milk'],
      );
      expect(updates, 0);

      final release = Completer<void>();
      repository.releaseBatch = release;
      final retry = store.copyMeal(today, 0);
      final repeatedTap = store.copyMeal(today, 0);
      expect(repository.batchAttempts, 2);
      expect(store.nutritionFor(today).amount(Nutrient.energy), 60);

      release.complete();
      await Future.wait([retry, repeatedTap]);
      expect(updates, 1);
      final reopened = FitnessStore(
        repository,
        FakeReminders(),
        clock: testTime,
      );
      await reopened.open();
      expect(
        reopened.food
            .where((entry) => entry.day == today)
            .map((entry) => entry.name),
        ['牛奶', '鸡蛋', '面包'],
      );
      final totals = reopened.nutritionFor(today);
      expect(totals.amount(Nutrient.energy), 452);
      expect(totals.amount(Nutrient.protein), 13);
      expect(totals.amount(Nutrient.carbs), 47);
      expect(reopened.nutritionFor(yesterday).amount(Nutrient.energy), 392);
    },
  );

  testWidgets('the offscreen food name still validates and can be corrected', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 380);
    tester.platformDispatcher.textScaleFactorTestValue = 1.35;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final store = FitnessStore(
      MemoryRepository(),
      FakeReminders(),
      clock: testTime,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: FoodEditor(store, store.today, 0),
        theme: fitnessTheme(),
      ),
    );
    await tester.pumpAndSettle();

    final field = find.widgetWithText(TextFormField, '食物名称');
    expect(field.hitTestable(), findsOneWidget);
    await tester.fling(find.byType(ListView), const Offset(0, -700), 2500);
    await tester.pumpAndSettle();
    expect(field.hitTestable(), findsNothing);

    final save = find.text('保存食物');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(store.food, isEmpty);
    expect(field.hitTestable(), findsOneWidget);
    expect(find.text('请输入食物名称'), findsOneWidget);

    await tester.enterText(field, '鸡蛋');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(store.food.single.name, '鸡蛋');
  });
}
