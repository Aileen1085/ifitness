import 'dart:convert';

import 'package:exercise_diary/food_catalog.dart';
import 'package:exercise_diary/food_catalog_view.dart';
import 'package:exercise_diary/main.dart';
import 'package:exercise_diary/models.dart';
import 'package:exercise_diary/nutrition.dart';
import 'package:exercise_diary/repository.dart';
import 'package:exercise_diary/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fitness_flow_test.dart' show FakeReminders, MemoryRepository, testTime;

void main() {
  test(
    'retains old meals and saves targets, sources and milliliters',
    () async {
      final repository = MemoryRepository();
      final now = dayKey(testTime());
      await repository.put(
        Record('food', 'old', now, {
          'id': 'old',
          'day': now,
          'meal': 0,
          'name': '自定义早餐',
          'grams': 50,
          'calories': 100,
          'carbs': 0,
        }),
      );
      final store = FitnessStore(repository, FakeReminders(), clock: testTime);
      await store.open();
      final old = store.food.single;
      expect(old.amount, 50);
      expect(old.unit, FoodUnit.grams);
      final yesterday = dayKey(testTime().subtract(const Duration(days: 1)));
      await store.saveFood(
        FoodEntry(
          'drink',
          yesterday,
          0,
          '酸奶饮料',
          250,
          150,
          protein: 5,
          fat: 2,
          unit: FoodUnit.milliliters,
          source: packagedFoodSource,
        ),
      );
      await store.copyMeal(now, 0);
      await store.saveNutrition(
        const NutritionSettings(
          goal: NutritionGoal(carbs: 240, protein: 90, fat: 60),
          profile: NutritionProfile(
            activity: ActivityLevel.light,
            measuredResting: 1400,
          ),
        ),
      );

      final reopened = FitnessStore(
        repository,
        FakeReminders(),
        clock: testTime,
      );
      await reopened.open();
      final copy = reopened.food.singleWhere(
        (entry) => entry.day == now && entry.id != old.id,
      );
      expect(copy.unit, FoodUnit.milliliters);
      expect(copy.source, packagedFoodSource);
      expect(copy.amount, 250);
      final facts = reopened.nutritionFor(now);
      expect(facts.amount(Nutrient.energy), 250);
      expect(facts.amount(Nutrient.carbs), 0);
      expect(facts.missing(Nutrient.carbs), 1);
      expect(facts.amount(Nutrient.protein), 5);
      expect(facts.amount(Nutrient.fat), 2);
      expect(reopened.nutritionFor('2026-11-20').amount(Nutrient.fat), isNull);
      expect(reopened.nutritionSettings.goal?.protein, 90);
      expect(reopened.nutritionSettings.profile?.measuredResting, 1400);
    },
  );

  test('estimates maintenance macros using measured resting or body data', () {
    const measured = NutritionProfile(
      activity: ActivityLevel.light,
      measuredResting: 1400,
    );
    final first = measured.estimate()!;
    expect(first.maintenance, 2100);
    expect(first.goal.carbs, 262.5);
    expect(first.goal.protein, 105);
    expect(first.goal.fat, 70);
    expect(first.goal.calories, 2100);

    const profile = NutritionProfile(
      activity: ActivityLevel.moderate,
      sex: MetabolicSex.female,
      age: 30,
      height: 165,
      weight: 60,
    );
    final estimate = profile.estimate()!;
    expect(estimate.resting, 1320.25);
    expect(estimate.maintenance, closeTo(2376.45, 0.001));
    expect(estimate.goal.calories, closeTo(2376.45, 1));
    expect(
      const NutritionProfile(
        activity: ActivityLevel.high,
        measuredResting: 1e308,
      ).estimate(),
      isNull,
    );
  });

  test(
    'changes the energy and macro split per intent and limits automatic deficits',
    () {
      const profile = NutritionProfile(
        activity: ActivityLevel.light,
        measuredResting: 1400,
      );
      final cut = profile.estimate(NutritionIntent.fatLoss)!.goal;
      final gain = profile.estimate(NutritionIntent.muscleGain)!.goal;
      expect(cut.calories, closeTo(1890, .5));
      expect(cut.carbs, 212.6);
      expect(cut.protein, 118.1);
      expect(cut.fat, 63);
      expect(gain.calories, closeTo(2205, .5));
      expect(gain.carbs, 275.6);
      expect(gain.protein, 137.8);
      expect(gain.fat, 61.3);

      const belowWeight = NutritionProfile(
        activity: ActivityLevel.light,
        height: 165,
        weight: 46,
        age: 30,
        sex: MetabolicSex.female,
      );
      expect(belowWeight.estimate(NutritionIntent.fatLoss), isNull);
      expect(belowWeight.estimate(), isNotNull);
      const atFloor = NutritionProfile(
        activity: ActivityLevel.light,
        measuredResting: 820,
      );
      expect(atFloor.estimate(NutritionIntent.fatLoss)?.goal.calories, 1200);
      const belowFloor = NutritionProfile(
        activity: ActivityLevel.light,
        measuredResting: 750,
      );
      expect(belowFloor.estimate(NutritionIntent.fatLoss), isNull);
    },
  );

  test('reads package search hits and preserves missing label values', () {
    final items = decodePackagedFoods(
      jsonEncode({
        'hits': [
          {
            'code': '12345',
            'product_name': {'zh': '低糖牛奶', 'en': 'Milk'},
            'brands': ['xx:Example'],
            'nutriments': {
              'energy_100g': 418.4,
              'proteins_100g': '3.1',
              'carbohydrates_100g': 4,
              'fat_100g': 0,
              'sodium_100g': 0.048,
              'calcium_100g': 0.12,
              'sugars_100g': -1,
            },
          },
          {'code': '98765', 'product_name': '只有品名的食品'},
          {'code': '98765', 'product_name': '重复结果'},
        ],
      }),
    );
    expect(items.map((item) => item.name), ['低糖牛奶', '只有品名的食品']);
    final milk = items.first;
    expect(milk.brand, 'Example');
    expect(milk.unit, isNull);
    expect(milk.nutrients[Nutrient.energy], closeTo(100, 0.001));
    expect(milk.nutrients[Nutrient.protein], 3.1);
    expect(milk.nutrients[Nutrient.fat], 0);
    expect(milk.nutrients[Nutrient.sodium], 48);
    expect(milk.nutrients[Nutrient.calcium], 120);
    expect(milk.nutrients[Nutrient.sugars], isNull);
    expect(items.last.nutrients, isEmpty);
  });

  testWidgets(
    'picks a local food, scales its portion and sets an estimated goal',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(430, 970);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final store = FitnessStore(
        MemoryRepository(),
        FakeReminders(),
        clock: testTime,
      );

      await tester.runAsync(FoodItem.loadLocal);
      await tester.pumpWidget(FitnessApp(store));
      await tester.pumpAndSettle();

      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('饮食'));
      await tap(find.byKey(const ValueKey('add-food-0')));
      await tap(find.text('从食品库选择'));
      await tester.enterText(find.byKey(const ValueKey('food-search')), '白饭');
      await tester.pumpAndSettle();
      await tap(find.text('熟白米饭'));
      expect(find.text('每 100 g'), findsOneWidget);
      expect(find.text('膳食纤维'), findsOneWidget);
      await tap(find.text('使用这项食品'));
      await tester.enterText(find.byKey(const ValueKey('food-amount')), '150');
      await tester.pumpAndSettle();
      await tap(find.text('保存食物'));
      expect(store.food.single.amount, 150);
      expect(store.food.single.calories, 195);
      expect(store.food.single.carbs, closeTo(42.26, .02));
      expect(find.text('195'), findsOneWidget);

      await tester.drag(find.byType(ListView).last, const Offset(0, 750));
      await tester.pumpAndSettle();
      await tap(find.text('设定目标'));
      await tap(find.text('估算推荐摄入'));
      await tap(find.text('已知基础代谢'));
      await tester.enterText(
        find.widgetWithText(TextFormField, '基础代谢（千卡/日）'),
        '1400',
      );
      await tap(find.text('日常活动量'));
      await tap(find.text('以久坐或轻体力活动为主').last);
      await tap(find.text('计算参考摄入'));
      expect(find.text('2100'), findsOneWidget);
      await tap(find.widgetWithText(ChoiceChip, '增肌'));
      expect(find.text('2205'), findsOneWidget);
      await tap(find.widgetWithText(ChoiceChip, '减脂'));
      expect(find.text('1890'), findsOneWidget);
      await tap(find.text('填入每日目标'));
      await tester.enterText(find.byKey(const ValueKey('goal-fat')), '60');
      await tester.enterText(find.byKey(const ValueKey('goal-energy')), '1900');
      await tap(find.text('保存目标'));
      final reopened = FitnessStore(
        store.repository,
        FakeReminders(),
        clock: testTime,
      );
      await reopened.open();
      expect(reopened.nutritionSettings.intent, NutritionIntent.fatLoss);
      expect(reopened.nutritionSettings.goal?.calories, 1900);
      expect(reopened.nutritionSettings.goal?.carbs, 212.6);
      expect(reopened.nutritionSettings.goal?.protein, 118.1);
      expect(reopened.nutritionSettings.goal?.fat, 60);
      expect(find.text('目标 1900 千卡 · 减脂'), findsOneWidget);
      expect(find.text('目标 212.6 g'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('network failures leave local foods searchable', (tester) async {
    await tester.runAsync(FoodItem.loadLocal);
    await tester.pumpWidget(
      MaterialApp(
        home: FoodCatalogPage(
          initialQuery: '白饭',
          onlineSearch: (_) async => throw const FormatException('offline'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('联网搜包装食品'));
    await tester.pumpAndSettle();
    expect(find.text('联网食品库暂时无法返回结果，请稍后再试。'), findsOneWidget);
    expect(find.text('熟白米饭'), findsOneWidget);
  });
}
