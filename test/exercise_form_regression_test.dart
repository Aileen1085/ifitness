import 'package:exercise_diary/exercise_views.dart';
import 'package:exercise_diary/store.dart';
import 'package:exercise_diary/ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'fitness_flow_test.dart' show FakeReminders, MemoryRepository, testTime;

void main() {
  for (final name in ['我的训练动作', '']) {
    testWidgets(
      name.isEmpty
          ? 'rejects a blank custom action name when it is offscreen'
          : 'keeps a custom action name when it scrolls offscreen',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 500);
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final store = FitnessStore(
          MemoryRepository(),
          FakeReminders(),
          clock: testTime,
        );
        await tester.pumpWidget(
          MaterialApp(theme: fitnessTheme(), home: CustomExercisePage(store)),
        );
        await tester.pumpAndSettle();

        final nameField = find.byKey(const ValueKey('custom-name'));
        await tester.enterText(nameField, name);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.fling(find.byType(ListView), const Offset(0, -1200), 2400);
        await tester.pumpAndSettle();
        expect(nameField, findsNothing);
        await tester.tap(find.text('保存动作'));
        await tester.pumpAndSettle();

        if (name.isEmpty) {
          expect(store.custom, isEmpty);
          expect(find.text('请输入动作名称'), findsOneWidget);
        } else {
          expect(store.custom.single.name, name);
        }
      },
    );
  }
}
