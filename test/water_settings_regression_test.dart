import 'package:exercise_diary/daily_views.dart';
import 'package:exercise_diary/main.dart';
import 'package:exercise_diary/models.dart';
import 'package:exercise_diary/reminders.dart';
import 'package:exercise_diary/store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fitness_flow_test.dart' show FakeReminders, MemoryRepository, testTime;

class _RecordingReminders extends FakeReminders {
  bool allowed = true;
  List<int> scheduledMinutes = [];

  @override
  Future<ReminderState> reconcile(
    ReminderSettings settings,
    int todayTotal,
  ) async {
    scheduledMinutes = settings.enabled && allowed ? settings.minutes : [];
    return (
      allowed: allowed,
      scheduledUntil: scheduledMinutes.isEmpty
          ? null
          : DateTime(2026, 11, 24, 9),
      failed: false,
    );
  }
}

void main() {
  testWidgets('unsaved edits leave the previous reminder times scheduled', (
    tester,
  ) async {
    final repository = MemoryRepository();
    final reminders = _RecordingReminders();
    final store = FitnessStore(repository, reminders, clock: testTime);
    await store.saveSettings(
      const ReminderSettings(enabled: true, fixed: [540, 840]),
    );
    await tester.pumpWidget(MaterialApp(home: WaterSettingsPage(store)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存喝水设置'));
    await tester.pumpAndSettle();

    final afternoonChip = find.widgetWithText(InputChip, '14:00');
    tester.widget<InputChip>(afternoonChip).onDeleted!();
    await tester.pumpAndSettle();
    expect(afternoonChip, findsNothing);

    await store.reconcile();
    expect(reminders.scheduledMinutes, [540, 840]);
    final reopened = FitnessStore(repository, FakeReminders(), clock: testTime);
    await reopened.open();
    expect(reopened.settings.fixed, [540, 840]);

    await tester.tap(find.text('保存喝水设置'));
    await tester.pumpAndSettle();
    expect(reminders.scheduledMinutes, [540]);
  });

  testWidgets('notification status updates on resume without resetting edits', (
    tester,
  ) async {
    final reminders = _RecordingReminders()..allowed = false;
    final store = FitnessStore(MemoryRepository(), reminders, clock: testTime);
    await store.saveSettings(const ReminderSettings(enabled: true));
    await tester.pumpWidget(FitnessApp(store));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, '设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('喝水目标与提醒'));
    await tester.pumpAndSettle();

    final denied = find.text('系统未允许通知，仍可手动记水。');
    final goal = find.widgetWithText(TextFormField, '目标 mL');
    expect(denied, findsOneWidget);
    await tester.enterText(goal, '2100');
    await tester.pump();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    reminders.allowed = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(denied, findsNothing);
    expect(find.textContaining('已安排至 11月24日 09:00'), findsOneWidget);
    expect(find.text('2100'), findsOneWidget);
    expect(store.settings.goal, 1800);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
