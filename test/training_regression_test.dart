import 'dart:async';

import 'package:exercise_diary/catalog.dart';
import 'package:exercise_diary/models.dart';
import 'package:exercise_diary/pulldown_views.dart';
import 'package:exercise_diary/repository.dart';
import 'package:exercise_diary/store.dart';
import 'package:exercise_diary/training_views.dart';
import 'package:exercise_diary/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fitness_flow_test.dart' show FakeReminders, MemoryRepository, testTime;

class _PendingWorkoutWrites extends MemoryRepository {
  final ready = Completer<void>();

  @override
  Future<void> put(Record value) async {
    if (value.kind == 'workout') await ready.future;
    await super.put(value);
  }
}

class _CompletedWorkoutWrites extends MemoryRepository {
  final savedIds = <String>[];
  Completer<void>? hold;

  @override
  Future<void> put(Record value) async {
    if (value.kind == 'workout' && value.data['savedAt'] != null) {
      savedIds.add(value.id);
      final pending = hold;
      if (pending != null) await pending.future;
    }
    await super.put(value);
  }
}

Future<void> _open(
  WidgetTester tester,
  Widget page, {
  bool compact = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = compact
      ? const Size(360, 380)
      : const Size(420, 940);
  if (compact) tester.platformDispatcher.textScaleFactorTestValue = 1.35;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(MaterialApp(home: page, theme: fitnessTheme()));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollToBottom(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  for (var i = 0; i < 3; i++) {
    await tester.fling(find.byType(ListView), const Offset(0, -700), 2200);
    await tester.pumpAndSettle();
  }
}

Future<void> _chooseNarrowPulldown(WidgetTester tester) async {
  await _tap(tester, find.text('添加动作'));
  await tester.enterText(
    find.byKey(const ValueKey('exercise-search')),
    'Lat Pulldown',
  );
  await tester.pumpAndSettle();
  await _tap(tester, find.text('正握高位下拉'));
  await _tap(tester, find.text('窄距正握'));
  await _tap(tester, find.text('添加这个动作'));
}

void main() {
  testWidgets('an edited completed set stays in the saved report', (
    tester,
  ) async {
    final repository = MemoryRepository();
    final store = FitnessStore(repository, FakeReminders(), clock: testTime);
    final exercise = builtInExercises.singleWhere(
      (item) => item.id == 'db-bench',
    );
    await store.saveWorkout(
      Workout('saved', '卧推动作', store.today, testTime(), [
        LoggedExercise('bench', Target(exercise), [
          SetEntry('one', load: 20, amount: 10, done: true),
          SetEntry('two', load: 20, amount: 10, done: true),
        ]),
      ], savedAt: testTime()),
    );
    await _open(tester, ReportPage(store, store.today));
    final report = find.byType(ReportPage);
    final reportRoute = ModalRoute.of(tester.element(report));
    final edit = find.byWidgetPredicate(
      (widget) => widget is IconButton && widget.tooltip == '编辑记录',
    );
    final editRecord = tester.widget<IconButton>(edit).onPressed!;
    editRecord();
    editRecord();
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutEditor, skipOffstage: false), findsOneWidget);

    final reps = find.byKey(const ValueKey('one/amount/0'));
    await tester.ensureVisible(reps);
    await tester.enterText(reps, '');
    await tester.pumpAndSettle();
    final save = find.byKey(const ValueKey('save-workout'));
    await _tap(tester, save);

    expect(find.text('编辑训练'), findsOneWidget);
    expect(find.text('请更正已完成组的重量、次数或时长后再保存。'), findsOneWidget);
    expect(store.report(store.today).groupCount, 2);
    expect(store.saved.single.exercises.single.sets.first.amount, 10);

    await tester.enterText(reps, '11');
    await tester.pumpAndSettle();
    await _tap(tester, save);
    expect(find.text('训练日报'), findsOneWidget);
    expect(ModalRoute.of(tester.element(report)), same(reportRoute));
    expect(find.text('20 kg × 11'), findsOneWidget);
    expect(find.text('20 kg × 10'), findsOneWidget);

    final reopened = FitnessStore(repository, FakeReminders(), clock: testTime);
    await reopened.open();
    expect(reopened.report(reopened.today).groupCount, 2);
    expect(reopened.report(reopened.today).sessions.single.id, 'saved');
    expect(
      reopened.saved.single.exercises.single.completed.map((set) => set.amount),
      [11, 10],
    );

    await _tap(tester, find.textContaining('查看当天饮食'));
    expect(find.text('饮食记录'), findsOneWidget);
    await _tap(tester, find.text('热量收支'));
    expect(find.byType(ReportPage, skipOffstage: false), findsOneWidget);
    expect(ModalRoute.of(tester.element(report)), same(reportRoute));
    expect(find.text('20 kg × 11'), findsOneWidget);
  });

  testWidgets(
    'rapid saves from a daily report write once and reuse that report',
    (tester) async {
      final repository = _CompletedWorkoutWrites();
      final store = FitnessStore(repository, FakeReminders(), clock: testTime);
      final exercise = builtInExercises.singleWhere(
        (item) => item.name == '标准俯卧撑',
      );
      await store.saveWorkout(
        Workout('previous', '已记录的训练', store.today, testTime(), [
          LoggedExercise('pushup', Target(exercise), [
            SetEntry('previous-set', amount: 10, done: true),
          ]),
        ], savedAt: testTime()),
      );
      await _open(tester, ReportPage(store, store.today));
      final report = find.byType(ReportPage);
      final reportRoute = ModalRoute.of(tester.element(report));
      await _tap(tester, find.text('补记训练'));
      await _tap(tester, find.text('添加动作'));
      await _tap(tester, find.byTooltip('添加标准俯卧撑'));
      await _tap(tester, find.byTooltip('完成本组'));
      final draftId = store.drafts.single.id;

      final pending = Completer<void>();
      repository.hold = pending;
      final save = find.byKey(const ValueKey('save-workout'));
      await tester.tap(save);
      await tester.tap(save);
      await tester.pump();
      expect(repository.savedIds, ['previous', draftId]);
      expect(store.report(store.today).sessions, hasLength(1));

      pending.complete();
      await tester.pumpAndSettle();
      expect(repository.savedIds, ['previous', draftId]);
      expect(store.drafts, isEmpty);
      expect(find.byType(ReportPage, skipOffstage: false), findsOneWidget);
      expect(ModalRoute.of(tester.element(report)), same(reportRoute));
      expect(tester.widget<StatStrip>(find.byType(StatStrip)).stats, [
        ('2', '训练场次'),
        ('2', '完成组数'),
        ('1', '练过的动作'),
      ]);
      final reopened = FitnessStore(
        repository,
        FakeReminders(),
        clock: testTime,
      );
      await reopened.open();
      expect(
        reopened.report(store.today).sessions.map((session) => session.id),
        unorderedEquals(['previous', draftId]),
      );
    },
  );

  testWidgets('double tapping free training makes one draft', (tester) async {
    final repository = _PendingWorkoutWrites();
    final store = FitnessStore(repository, FakeReminders(), clock: testTime);
    await _open(tester, TrainingPage(store));

    final start = find.widgetWithText(OutlinedButton, '自由训练');
    await tester.tap(start);
    await tester.tap(start);
    repository.ready.complete();
    await tester.pumpAndSettle();

    expect(find.text('记录训练'), findsOneWidget);
    expect(store.drafts, hasLength(1));

    await tester.pageBack();
    await tester.pumpAndSettle();
    await _tap(tester, start);
    expect(store.drafts, hasLength(2));
  });

  testWidgets('scrolled-off plan name and set count are still validated', (
    tester,
  ) async {
    final store = FitnessStore(
      MemoryRepository(),
      FakeReminders(),
      clock: testTime,
    );
    final plan = Plan('p', '原计划', [
      1,
    ], List.generate(4, (_) => Target(builtInExercises.first)));
    await store.savePlan(plan);
    await _open(tester, PlanEditor(store, plan: plan), compact: true);

    final name = find.byKey(const ValueKey('plan-name'));
    await tester.enterText(name, '');
    await _scrollToBottom(tester);
    expect(name, findsNothing);
    final save = find.byKey(const ValueKey('save-plan'));
    await _tap(tester, save);
    expect(store.plans.single.name, '原计划');
    expect(find.text('请输入计划名称'), findsOneWidget);

    final list = find.byType(ListView);
    await tester.fling(list, const Offset(0, 900), 3500);
    await tester.pumpAndSettle();
    await tester.enterText(name, '原计划');
    final firstGroups = find.descendant(
      of: find.widgetWithText(Surface, '1. 标准俯卧撑'),
      matching: find.widgetWithText(TextFormField, '目标组数'),
    );
    await tester.scrollUntilVisible(
      firstGroups,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(firstGroups, '101');
    await _scrollToBottom(tester);
    expect(firstGroups, findsNothing);

    await _tap(tester, save);
    expect(find.text('编辑计划'), findsOneWidget);
    expect(store.plans.single.targets.first.sets, 3);
    expect(find.text('请检查「标准俯卧撑」的组数、次数、时长或配重。'), findsOneWidget);
  });

  testWidgets('narrow grip chosen in the library carries into a plan', (
    tester,
  ) async {
    final store = FitnessStore(
      MemoryRepository(),
      FakeReminders(),
      clock: testTime,
    );
    await _open(tester, PlanEditor(store));
    await tester.enterText(find.byKey(const ValueKey('plan-name')), '窄距训练');
    await _chooseNarrowPulldown(tester);
    expect(
      tester.widget<GripPicker>(find.byType(GripPicker)).selected,
      OverhandPulldownGrip.narrow,
    );

    await _tap(tester, find.byKey(const ValueKey('save-plan')));
    expect(store.plans.single.targets.single.grip, OverhandPulldownGrip.narrow);
  });

  testWidgets('narrow grip chosen in the library carries into a free workout', (
    tester,
  ) async {
    final store = FitnessStore(
      MemoryRepository(),
      FakeReminders(),
      clock: testTime,
    );
    await _open(tester, TrainingPage(store));
    await _tap(tester, find.widgetWithText(OutlinedButton, '自由训练'));
    await _chooseNarrowPulldown(tester);

    final added = store.drafts.single.exercises.single;
    expect(added.target.grip, OverhandPulldownGrip.narrow);
    expect(added.sets.single.grip, OverhandPulldownGrip.narrow);
  });
}
