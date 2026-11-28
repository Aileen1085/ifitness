import 'dart:convert';

import 'package:exercise_diary/catalog.dart';
import 'package:exercise_diary/exercise_media.dart';
import 'package:exercise_diary/main.dart';
import 'package:exercise_diary/models.dart';
import 'package:exercise_diary/muscle_map.dart';
import 'package:exercise_diary/reminders.dart';
import 'package:exercise_diary/repository.dart';
import 'package:exercise_diary/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_10y.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

class MemoryRepository implements Repository {
  final records = <(String, String), Record>{};

  @override
  Future<List<Record>> read() async => records.values.toList();

  @override
  Future<void> put(Record value) => putAll([value]);

  @override
  Future<void> putAll(List<Record> values) async {
    records.addAll({
      for (final value in values)
        (value.kind, value.id): Record(
          value.kind,
          value.id,
          value.day,
          jsonDecode(jsonEncode(value.data)) as Json,
        ),
    });
  }

  @override
  Future<void> remove(String kind, String id) async =>
      records.remove((kind, id));
  @override
  Future<void> clear() async => records.clear();
}

class FakeReminders implements ReminderService {
  int? lastTotal;
  @override
  Future<bool> request() async => true;
  @override
  Future<ReminderState> reconcile(
    ReminderSettings settings,
    int todayTotal,
  ) async {
    lastTotal = todayTotal;
    return (allowed: true, scheduledUntil: null, failed: false);
  }
}

DateTime testTime() => DateTime(2026, 11, 23, 18);

void main() {
  testWidgets('dark large-text navigation keeps the selected calendar month', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final store = FitnessStore(
      MemoryRepository(),
      FakeReminders(),
      clock: testTime,
    );
    final exercise = builtInExercises.singleWhere((item) => item.supportsGrip);
    await store.savePlan(
      Plan('large-text-plan', '周一背部', [1], [Target(exercise, load: 30)]),
    );
    await tester.pumpWidget(FitnessApp(store));
    await tester.pumpAndSettle();
    final start = find.text('开始训练');
    expect(Theme.of(tester.element(start)).brightness, Brightness.dark);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('save-workout')), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -425));
    await tester.pumpAndSettle();
    expect(find.text('第 1 组 · 宽距正握'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(NavigationDestination, '日历'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('上一月'));
    await tester.pumpAndSettle();
    expect(find.text('2026年10月'), findsOneWidget);
    tester.view.physicalSize = const Size(960, 800);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.text('2026年10月'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('no-equipment naming also applies to older saved exercises', () {
    final bridge = builtInExercises.singleWhere(
      (exercise) => exercise.id == 'bridge',
    );
    final oldBridge = Exercise.fromJson({
      ...bridge.toJson(),
      'name': '徒手臀桥',
      'equipment': '徒手',
    });

    expect(oldBridge.id, bridge.id);
    expect(oldBridge.name, '无器械臀桥');
    expect(oldBridge.metadata, contains('无器械'));
    expect(oldBridge.matches('徒手臀桥', null, noEquipment, false), isTrue);
    expect(bridge.matches('无器械', null, noEquipment, false), isTrue);
  });

  test(
    'pulldown search aliases keep both overhand widths under one exercise',
    () {
      for (final query in ['宽握高位下拉', '正手窄距下拉']) {
        final matches = builtInExercises.where(
          (exercise) => exercise.matches(query, '背', null, false),
        );
        expect(matches.map((exercise) => exercise.id), ['lat-pulldown']);
      }
      final reverse = builtInExercises.singleWhere(
        (exercise) => exercise.matches('反手高位下拉', '背', null, false),
      );
      expect(reverse.id, 'underhand-pulldown');
      expect(Exercise.fromJson(reverse.toJson()).grips, reverse.grips);
    },
  );

  testWidgets(
    'stretch filter shows timed exercises with a stretch muscle map',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 940);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final store = FitnessStore(
        MemoryRepository(),
        FakeReminders(),
        clock: testTime,
      );
      await tester.pumpWidget(FitnessApp(store));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(NavigationDestination, '训练'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看健身动作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('仅拉伸'));
      await tester.pumpAndSettle();
      expect(find.text('正握高位下拉'), findsNothing);
      await tester.enterText(
        find.byKey(const ValueKey('exercise-search')),
        '小臂',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('前臂屈肌拉伸'));
      await tester.pumpAndSettle();
      expect(find.text('手臂 · 无器械 · 拉伸 · 时长'), findsOneWidget);
      expect(find.text('珊瑚色示意拉伸部位'), findsOneWidget);
      expect(find.text('主要拉伸'), findsOneWidget);
      expect(tester.widget<MuscleMap>(find.byType(MuscleMap)).primary, [
        'forearm',
      ]);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'day reports merge saved sessions and exclude drafts and unchecked sets',
    () async {
      final repository = MemoryRepository();
      final store = FitnessStore(repository, FakeReminders(), clock: testTime);
      final item = builtInExercises.firstWhere((e) => e.id == 'lat-pulldown');
      final day = store.today;
      final plan = Plan('a', '背部训练', [1], [Target(item, load: 27.5)]);
      await store.savePlan(plan);
      final slot = store.schedule(day).single;
      final starts = await Future.wait([
        store.start(session: slot),
        store.start(session: slot),
      ]);
      final first = starts.first;
      expect(first.id, starts.last.id);
      expect(store.drafts.length, 1);
      first.exercises.single.sets.first.done = true;
      first.savedAt = testTime();
      await store.saveWorkout(first);
      final second = await store.start(plan: plan);
      second.exercises.single.sets.last
        ..load = 30
        ..done = true;
      await store.saveWorkout(second);
      expect(store.report(day).groupCount, 1);
      second.savedAt = testTime();
      await store.saveWorkout(second);

      final reopened = FitnessStore(
        repository,
        FakeReminders(),
        clock: testTime,
      );
      await reopened.open();
      expect(reopened.report(day).sessions.length, 2);
      expect(reopened.report(day).groupCount, 2);
      expect(reopened.report(day).exerciseCount, 1);
      expect(reopened.report('2026-11-22').sessions, isEmpty);
      expect(reopened.isComplete(store.schedule(day).single.slot), true);
      await reopened.deleteWorkout(first.id);
      await reopened.deleteWorkout(second.id);
      expect(reopened.trainedDays, isEmpty);
    },
  );

  test(
    'grip history separates completed sets and leaves legacy grip unknown',
    () async {
      final repository = MemoryRepository();
      final store = FitnessStore(repository, FakeReminders(), clock: testTime);
      final exercise = builtInExercises.singleWhere(
        (item) => item.supportsGrip,
      );
      final target = Target(exercise, grip: OverhandPulldownGrip.narrow);
      final plan = Plan('grip-plan', '下拉计划', [], [target]);
      await store.savePlan(plan);
      final session = await store.start(plan: plan, day: '2026-11-22');
      final action = session.exercises.single;
      expect(action.sets.first.grip, OverhandPulldownGrip.narrow);
      action.sets[0]
        ..load = 25
        ..done = true;
      action.sets[1]
        ..grip = OverhandPulldownGrip.wide
        ..load = 30
        ..done = true;
      action.sets[2]
        ..grip = OverhandPulldownGrip.wide
        ..load = 99;
      session.savedAt = testTime();
      await store.saveWorkout(session);
      await store.saveWorkout(
        Workout('legacy', '旧训练', '2026-11-21', DateTime(2026, 11, 21), [
          LoggedExercise('old-row', Target(exercise), [
            SetEntry('old-set', amount: 10, load: 35, done: true),
          ]),
        ], savedAt: DateTime(2026, 11, 21)),
      );

      final reopened = FitnessStore(
        repository,
        FakeReminders(),
        clock: testTime,
      );
      await reopened.open();
      expect(
        reopened.plans.single.targets.single.plannedGrip,
        OverhandPulldownGrip.narrow,
      );
      expect(
        reopened
            .exerciseHistory(exercise, grip: OverhandPulldownGrip.narrow)
            .single
            .sets
            .single
            .load,
        25,
      );
      expect(
        reopened
            .exerciseHistory(exercise, grip: OverhandPulldownGrip.wide)
            .single
            .sets
            .single
            .load,
        30,
      );
      final oldSet = reopened.exerciseHistory(exercise).single.sets.single;
      expect(oldSet.load, 35);
      expect(oldSet.grip, isNull);
      expect(reopened.report('2026-11-21').groupCount, 1);
    },
  );

  test(
    'reminder settings skip reached days and preserve tomorrow after undo',
    () async {
      zones.initializeTimeZones();
      final local = tz.getLocation('Asia/Shanghai');
      final now = tz.TZDateTime(local, 2026, 11, 23, 10);
      const settings = ReminderSettings(enabled: true, fixed: [540, 660, 1020]);
      final reached = reminderDates(now, settings, 1800);
      final undo = reminderDates(now, settings, 1550);
      expect(reached.length, 56);
      expect(reached.first.day, 24);
      expect(undo.first.hour, 11);
      expect(undo.first.day, 23);
      expect(undo.where((v) => v.day == 23).map((v) => v.hour), [11, 17]);
      expect(undo.where((v) => v.day == 24).map((v) => v.hour), [9, 11, 17]);

      final service = FakeReminders();
      final store = FitnessStore(MemoryRepository(), service, clock: testTime);
      final entry = await store.addWater(store.today, 250);
      expect(service.lastTotal, 250);
      await store.deleteWater(entry);
      expect(service.lastTotal, 0);
    },
  );

  testWidgets(
    'search and create exercises, plan, log weights, and open day report',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 940);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      final store = FitnessStore(
        MemoryRepository(),
        FakeReminders(),
        clock: testTime,
      );
      await tester.pumpWidget(FitnessApp(store));
      await tester.pumpAndSettle();

      Future<void> tap(Finder finder) async {
        await tester.pumpAndSettle();
        await Scrollable.ensureVisible(tester.element(finder), alignment: .35);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('记 ${store.settings.cup} mL'));
      expect(store.waterTotal(store.today), store.settings.cup);
      await tap(find.text('撤销'));
      expect(store.waterTotal(store.today), 0);

      await tap(find.widgetWithText(NavigationDestination, '训练'));
      await tap(find.text('新建计划'));
      await tester.enterText(find.byKey(const ValueKey('plan-name')), '周一背部');
      await tap(find.text('周一'));
      await tap(find.text('添加动作'));
      await tester.enterText(
        find.byKey(const ValueKey('exercise-search')),
        'Lat Pulldown',
      );
      await tester.pumpAndSettle();
      await tap(find.text('正握高位下拉'));
      expect(find.text('宽距正握'), findsOneWidget);
      expect(find.text('窄距正握'), findsOneWidget);
      expect(find.text('肌群图'), findsOneWidget);
      final cover =
          tester
                  .widget<Image>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is Image && widget.semanticLabel == '起始动作',
                    ),
                  )
                  .image
              as ResizeImage;
      expect(
        cover.imageProvider,
        const AssetImage('assets/movements/lat-pulldown_0.webp'),
      );
      expect(find.text(OverhandPulldownGrip.wide.steps.first), findsOneWidget);

      await tap(find.text('窄距正握'));
      expect(
        find.text(OverhandPulldownGrip.narrow.steps.first),
        findsOneWidget,
      );
      expect(find.text(OverhandPulldownGrip.wide.steps.first), findsNothing);
      final narrowFrame =
          tester
                  .widget<Image>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is Image && widget.semanticLabel == '起始动作',
                    ),
                  )
                  .image
              as ResizeImage;
      expect(
        narrowFrame.imageProvider,
        const AssetImage('assets/movements/lat-pulldown-narrow_0.webp'),
      );

      final motionButton = find.text('查看动图');
      await tester.ensureVisible(motionButton);
      await tester.tap(motionButton);
      await tester.pump();
      expect(find.text('暂停动图'), findsOneWidget);
      final narrowMotion =
          tester
                  .widget<Image>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is Image &&
                          widget.semanticLabel == '正握高位下拉 · 窄距正握循环动作示范',
                    ),
                  )
                  .image
              as ResizeImage;
      expect(
        narrowMotion.imageProvider,
        const AssetImage('assets/movements/lat-pulldown-narrow.webp'),
      );

      final wide = find.text('宽距正握');
      await tester.ensureVisible(wide);
      await tester.pump();
      await tester.tap(wide);
      await tester.pump();
      final wideMotion =
          tester
                  .widget<Image>(
                    find.byWidgetPredicate(
                      (widget) =>
                          widget is Image &&
                          widget.semanticLabel == '正握高位下拉 · 宽距正握循环动作示范',
                    ),
                  )
                  .image
              as ResizeImage;
      expect(
        wideMotion.imageProvider,
        const AssetImage('assets/movements/lat-pulldown.webp'),
      );
      expect(find.text(OverhandPulldownGrip.wide.steps.first), findsOneWidget);
      await tap(find.text('暂停动图'));
      await tap(find.text('添加这个动作'));
      await tap(find.text('窄距正握'));
      await tester.enterText(
        find.widgetWithText(TextFormField, '重量 kg'),
        '27.5',
      );
      await tap(find.text('添加动作'));
      await tester.enterText(
        find.byKey(const ValueKey('exercise-search')),
        'Face Pull',
      );
      await tester.pumpAndSettle();
      await tap(find.text('绳索面拉'));
      await tap(find.text('添加这个动作'));
      await tap(find.text('添加动作'));
      await tester.enterText(
        find.byKey(const ValueKey('exercise-search')),
        '器械后拉',
      );
      await tester.pumpAndSettle();
      await tap(find.text('新建自定义动作'));
      await tap(find.text('保存动作'));
      await tap(find.byKey(const ValueKey('save-plan')));
      expect(store.custom.single.name, '器械后拉');
      expect(store.plans.single.targets.length, 3);

      await tap(find.text('周一背部'));
      expect(find.text('计划详情'), findsOneWidget);
      final planMap = tester.widget<MuscleMap>(find.byType(MuscleMap));
      expect(
        planMap.primary,
        unorderedEquals(['lats', 'rearDelt', 'upperBack']),
      );
      expect(planMap.secondary, unorderedEquals(['biceps']));
      expect(find.text('窄距正握 · 配重 27.5 kg · 10 次 · 3 组'), findsOneWidget);
      expect(find.text('未设配重 · 10 次 · 3 组'), findsNWidgets(2));
      final planThumbnail = find.byType(ExerciseThumbnail).first;
      expect(tester.getSize(planThumbnail), const Size(112, 80));
      final planCover =
          tester
                  .widget<Image>(
                    find.descendant(
                      of: planThumbnail,
                      matching: find.byType(Image),
                    ),
                  )
                  .image
              as ResizeImage;
      expect(planCover.imageProvider, narrowFrame.imageProvider);

      await tap(find.text('编辑计划'));
      await tester.enterText(
        find.widgetWithText(TextFormField, '重量 kg').first,
        '30',
      );
      await tap(find.byKey(const ValueKey('save-plan')));
      expect(find.text('窄距正握 · 配重 30 kg · 10 次 · 3 组'), findsOneWidget);
      await tap(find.byType(BackButton));

      await tap(find.widgetWithText(NavigationDestination, '今天'));
      await tap(find.text('开始训练'));
      final work = store.drafts.single;
      expect(work.exercises.first.defaultGrip, OverhandPulldownGrip.narrow);
      final setId = work.exercises.first.sets.first.id;
      final load = find.byKey(ValueKey('$setId/load/0'));
      final reps = find.byKey(ValueKey('$setId/amount/0'));
      await tester.enterText(load, '27.5');
      await tester.enterText(reps, '12');
      await tap(
        find
            .descendant(
              of: find.byKey(ValueKey(setId)),
              matching: find.byType(IconButton),
            )
            .first,
      );
      await tap(find.text('宽距正握'));
      expect(find.text('第 1 组 · 窄距正握'), findsOneWidget);
      expect(find.text('第 2 组 · 宽距正握'), findsOneWidget);
      final nextId = work.exercises.first.sets[1].id;
      await tester.enterText(find.byKey(ValueKey('$nextId/load/0')), '32.5');
      await tap(
        find
            .descendant(
              of: find.byKey(ValueKey(nextId)),
              matching: find.byType(IconButton),
            )
            .first,
      );
      await tap(find.byKey(const ValueKey('save-workout')));

      expect(find.text('训练日报'), findsOneWidget);
      expect(find.text('27.5 kg × 12'), findsOneWidget);
      expect(find.text('第 1 组 · 窄距正握'), findsOneWidget);
      expect(find.text('第 2 组 · 宽距正握'), findsOneWidget);
      final thumbnail = find.byType(ExerciseThumbnail);
      expect(tester.getSize(thumbnail), const Size(112, 80));
      final reportCover =
          tester
                  .widget<Image>(
                    find.descendant(
                      of: thumbnail,
                      matching: find.byType(Image),
                    ),
                  )
                  .image
              as ResizeImage;
      expect(reportCover.imageProvider, cover.imageProvider);
      expect(store.report(store.today).groupCount, 2);
      expect(store.drafts, isEmpty);

      await tap(find.byTooltip('编辑记录'));
      await tap(find.text('配重历史'));
      expect(find.text('32.5 kg × 10'), findsOneWidget);
      expect(find.text('27.5 kg × 12'), findsNothing);
      await tap(find.text('窄距正握'));
      expect(find.text('27.5 kg × 12'), findsOneWidget);
      expect(find.text('32.5 kg × 10'), findsNothing);
      await tap(find.byType(BackButton));
      await tap(find.byType(BackButton));
      await tap(find.byType(BackButton));
      await tap(find.widgetWithText(NavigationDestination, '日历'));
      expect(find.text('健身日历'), findsOneWidget);
      expect(find.text('2026年11月'), findsOneWidget);
      expect(find.text('训练天数'), findsOneWidget);
      await tap(find.byTooltip('上一月'));
      expect(find.text('2026年10月'), findsOneWidget);
      await tap(find.text('本月'));
      expect(find.text('2026年11月'), findsOneWidget);
      await tap(find.byKey(const ValueKey('calendar-2026-11-22')));
      expect(find.text('当天没有训练记录。'), findsOneWidget);
      expect(find.text('补记训练'), findsOneWidget);
      await tap(find.byKey(const ValueKey('calendar-2026-11-23')));
      expect(find.text('训练日报'), findsOneWidget);
      expect(find.text('27.5 kg × 12'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
