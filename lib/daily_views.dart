import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'calendar_view.dart';
import 'companion_cat.dart';
import 'exercise_views.dart';
import 'food_views.dart';
import 'models.dart';
import 'nutrition.dart';
import 'store.dart';
import 'training_views.dart';
import 'ui.dart';

class TodayPage extends StatefulWidget {
  const TodayPage(this.store, {super.key});
  final FitnessStore store;
  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  String? selectedDay;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final day = selectedDay ?? store.today;
      final date = DateTime.parse(day);
      final report = store.report(day);
      final next = store
          .schedule(day)
          .where((entry) => !store.isComplete(entry.slot))
          .firstOrNull;
      final draft = store.drafts
          .where((w) => w.day == day && (next == null || w.slot == next.slot))
          .firstOrNull;
      final nutrition = store.nutritionFor(day);
      final calories = nutrition.amount(Nutrient.energy);
      final weight = store.weightFor(day);
      final total = store.waterTotal(day);
      final goal = store.settings.goal;
      final weekCount = store.weekCount(day);
      final logged = report.sessions.isNotEmpty;
      final companionMessage = switch ((
        day == store.today,
        draft != null,
        logged,
        next != null,
      )) {
        (false, _, _, _) => '我陪你一起翻翻训练日记。',
        (true, true, _, _) => '想继续训练时，我就在这里。',
        (true, false, true, _) => '今天的训练记好啦，陪你休息一会儿。',
        (true, false, false, true) => '今天有训练计划，我陪你一起开始。',
        _ => '想活动一下的时候，我陪你。',
      };
      final title =
          draft?.name ?? next?.plan.name ?? (logged ? '训练已记录' : '暂无训练安排');
      final summary = draft != null
          ? '已记录 ${draft.completedGroups} 组'
          : next != null
          ? '${next.plan.targets.length} 个动作 · ${next.plan.targets.where((target) => target.exercise.measure != Measure.cardio).fold(0, (count, target) => count + target.sets)} 组计划'
          : logged
          ? '${report.sessions.length} 场训练 · ${report.groupCount} 组'
          : '本周已完成 $weekCount 场训练';

      final ink = TrainingFeature.ink(context);
      final muted = TrainingFeature.muted(context);
      final weightHistory = store.weightWeek(day);
      final historyValues = weightHistory.whereType<WeightEntry>().toList();
      final progress = (total / goal).clamp(0.0, 1.0);
      final waterTint = context.darkMode
          ? AppColors.waterDark
          : AppColors.waterLight;
      final waterInk = context.darkMode
          ? AppColors.waterDarkInk
          : AppColors.waterInk;
      final recentDays = store.trainedDays;
      final week = [
        for (var i = 0; i < 7; i++)
          recentDays.contains(
            dayKey(
              DateTime(date.year, date.month, date.day - date.weekday + 1 + i),
            ),
          ),
      ];

      return PageBody(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${dayLabel(date)} · ${weekdays[date.weekday - 1]}',
                      style: context.type.bodySmall,
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Semantics(
                      header: true,
                      child: Text(
                        selectedDay == null ? '今天' : '当天记录',
                        style: context.type.headlineLarge,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                tooltip: '切换日期',
                style: IconButton.styleFrom(
                  backgroundColor: context.colors.surface,
                  foregroundColor: context.colors.primary,
                ),
                icon: const Icon(Icons.calendar_today_outlined),
                onPressed: () async {
                  final picked = await chooseDay(context, store, initial: date);
                  if (mounted && picked != null) {
                    final key = dayKey(picked);
                    setState(
                      () => selectedDay = key == store.today ? null : key,
                    );
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: AppSpace.lg),
          Material(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              minTileHeight: AppSpace.target,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpace.lg,
              ),
              leading: Icon(
                Icons.search_rounded,
                color: context.colors.onSurfaceVariant,
              ),
              title: Text('找动作', style: context.type.bodyMedium),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: context.colors.onSurfaceVariant,
              ),
              onTap: () => openPage<void>(context, ExerciseLibrary(store)),
            ),
          ),
          const SizedBox(height: AppSpace.lg),
          TrainingFeature(
            onCompanionTap: () => openCompanionCat(context, companionMessage),
            action: next != null && draft == null
                ? PopupMenuButton<String>(
                    tooltip: '调整训练安排',
                    icon: Icon(Icons.more_horiz, color: ink),
                    onSelected: (item) => _adjust(context, next, date, item),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'move', child: Text('改期')),
                      PopupMenuItem(value: 'skip', child: Text('跳过本次')),
                    ],
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.fitness_center_rounded, color: muted, size: 18),
                    const SizedBox(width: AppSpace.sm),
                    Flexible(
                      child: Text(
                        '训练',
                        style: context.type.labelLarge?.copyWith(color: muted),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: context.type.headlineMedium?.copyWith(color: ink),
                  ),
                ),
                const SizedBox(height: AppSpace.xs),
                Text(
                  summary,
                  style: context.type.bodySmall?.copyWith(color: muted),
                ),
                const SizedBox(height: AppSpace.lg),
                Wrap(
                  spacing: AppSpace.sm,
                  runSpacing: AppSpace.sm,
                  children: [
                    if (logged && draft == null && next == null)
                      FilledButton.icon(
                        style: TrainingFeature.actionStyle(context),
                        onPressed: () =>
                            openPage<void>(context, ReportPage(store, day)),
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('查看训练日报'),
                      )
                    else
                      FilledButton.icon(
                        style: TrainingFeature.actionStyle(context),
                        onPressed: draft == null
                            ? () => launchWorkout(
                                context,
                                store,
                                session: next,
                                day: day,
                              )
                            : () => openPage<void>(
                                context,
                                WorkoutEditor(store, draft.copy()),
                              ),
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(
                          draft != null
                              ? '继续记录'
                              : next == null
                              ? '开始记录'
                              : '开始训练',
                        ),
                      ),
                    if (logged && (draft != null || next != null))
                      OutlinedButton.icon(
                        style: TrainingFeature.secondaryStyle(context),
                        onPressed: () =>
                            openPage<void>(context, ReportPage(store, day)),
                        icon: const Icon(Icons.assignment_outlined),
                        label: const Text('查看训练日报'),
                      ),
                    if (logged && draft == null && next == null)
                      OutlinedButton(
                        style: TrainingFeature.secondaryStyle(context),
                        onPressed: () =>
                            launchWorkout(context, store, day: day),
                        child: const Text('再记一场'),
                      ),
                    if (!logged &&
                        draft == null &&
                        next == null &&
                        store.plans.isEmpty)
                      OutlinedButton(
                        style: TrainingFeature.secondaryStyle(context),
                        onPressed: () =>
                            openPage<void>(context, PlanEditor(store)),
                        child: const Text('新建计划'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SectionTitle('每日记录'),
          _metricPair(
            _DashboardMetric(
              label: '饮水',
              icon: Icons.water_drop_rounded,
              value: '$total',
              caption: '/ $goal mL',
              tint: waterTint,
              ink: waterInk,
              onTap: () => openPage<void>(context, WaterPage(store, day)),
              visualization: Semantics(
                label: '饮水目标进度',
                value: '${(100 * progress).round()}%',
                excludeSemantics: true,
                child: SizedBox.square(
                  dimension: 40,
                  child: CircularProgressIndicator(
                    value: progress,
                    color: waterInk,
                    strokeWidth: 4,
                    strokeCap: StrokeCap.round,
                    backgroundColor: waterTint,
                  ),
                ),
              ),
              footer: TextButton.icon(
                onPressed: () => addCup(context, store, day),
                style: TextButton.styleFrom(
                  alignment: AlignmentDirectional.centerStart,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text('记 ${store.settings.cup} mL'),
              ),
            ),
            _DashboardMetric(
              label: '饮食',
              icon: Icons.restaurant_rounded,
              value: calories == null ? '—' : number(calories),
              caption: calories == null ? '未记录热量' : '已记录千卡',
              tint: context.darkMode ? AppColors.foodDark : AppColors.foodLight,
              ink: context.darkMode ? AppColors.foodDarkInk : AppColors.foodInk,
              onTap: () => openPage<void>(context, FoodPage(store, day)),
              footer: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
                child: Text(
                  '${nutrition.count} 条记录',
                  style: context.type.bodySmall,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpace.md),
          _metricPair(
            _DashboardMetric(
              label: '体重',
              icon: Icons.monitor_weight_outlined,
              value: weight == null ? '—' : number(weight.kg),
              caption: weight == null ? '添加测量' : '公斤',
              tint: context.darkMode
                  ? AppColors.weightDark
                  : AppColors.weightLight,
              ink: context.darkMode
                  ? AppColors.weightDarkInk
                  : AppColors.weightInk,
              onTap: () => openPage<void>(context, WeightPage(store, day)),
              visualization: historyValues.length < 2
                  ? null
                  : Semantics(
                      label: '近七日体重走势',
                      child: SizedBox(
                        width: 48,
                        height: 40,
                        child: CustomPaint(
                          painter: _WeightTrend(
                            weightHistory,
                            historyValues.fold(
                                  0.0,
                                  (sum, entry) => sum + entry.kg,
                                ) /
                                historyValues.length,
                            context.darkMode
                                ? AppColors.weightDarkInk
                                : AppColors.weightInk,
                            context.colors.outlineVariant,
                          ),
                        ),
                      ),
                    ),
            ),
            _DashboardMetric(
              label: '本周训练',
              icon: Icons.calendar_month_outlined,
              value: '$weekCount',
              caption: '场已完成',
              tint: context.darkMode
                  ? AppColors.trainingDark
                  : AppColors.trainingLight,
              ink: context.darkMode
                  ? AppColors.trainingDarkInk
                  : AppColors.trainingInk,
              onTap: () => openPage<void>(context, CalendarScreen(store)),
              footer: Padding(
                padding: const EdgeInsets.only(top: AppSpace.sm),
                child: Semantics(
                  label:
                      '周一到周日，有 ${week.where((trained) => trained).length} 天完成训练',
                  excludeSemantics: true,
                  child: Row(
                    children: [
                      for (final trained in week)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsetsDirectional.only(
                              end: AppSpace.xs,
                            ),
                            child: Container(
                              height: AppSpace.xs,
                              decoration: BoxDecoration(
                                color: trained
                                    ? (context.darkMode
                                          ? AppColors.trainingDarkInk
                                          : AppColors.trainingInk)
                                    : context.colors.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.pill,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );

  Future<void> _adjust(
    BuildContext context,
    ScheduledPlan next,
    DateTime date,
    String item,
  ) async {
    final store = widget.store;
    if (item == 'move') {
      final target = await chooseDay(
        context,
        store,
        initial: date,
        future: true,
      );
      if (context.mounted && target != null) {
        await safeAction(context, () => store.move(next, dayKey(target)));
      }
    } else if (await confirm(context, '跳过这次训练？', '其他日期的计划照常。', '跳过') &&
        context.mounted) {
      await safeAction(context, () => store.move(next, null));
    }
  }

  Widget _metricPair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, bounds) {
      if (bounds.maxWidth < 292 ||
          MediaQuery.textScalerOf(context).scale(AppType.body) > 22) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            first,
            const SizedBox(height: AppSpace.md),
            second,
          ],
        );
      }
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: first),
            const SizedBox(width: AppSpace.md),
            Expanded(child: second),
          ],
        ),
      );
    },
  );
}

class _DashboardMetric extends StatelessWidget {
  const _DashboardMetric({
    required this.label,
    required this.icon,
    required this.value,
    required this.caption,
    required this.tint,
    required this.ink,
    required this.onTap,
    this.visualization,
    this.footer,
  });

  final String label, value, caption;
  final IconData icon;
  final Color tint, ink;
  final VoidCallback onTap;
  final Widget? visualization, footer;

  @override
  Widget build(BuildContext context) => Surface(
    onTap: onTap,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        PositionedDirectional(
          end: -AppSpace.xl,
          bottom: -AppSpace.xl,
          child: IgnorePointer(
            child: Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: tint.withValues(alpha: .28),
                  width: AppSpace.md,
                ),
              ),
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(label, style: context.type.titleMedium)),
                const SizedBox(width: AppSpace.xs),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: tint,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 17, color: ink),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(value, style: context.metricStyle),
                      Text(caption, style: context.type.bodySmall),
                    ],
                  ),
                ),
                if (visualization != null &&
                    MediaQuery.textScalerOf(context).scale(AppType.body) <= 19)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpace.xs,
                    ),
                    child: visualization!,
                  ),
              ],
            ),
            if (footer != null) footer!,
          ],
        ),
      ],
    ),
  );
}

class CalendarScreen extends StatelessWidget {
  const CalendarScreen(this.store, {super.key});
  final FitnessStore store;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('健身日历')),
    body: CalendarPage(store),
  );
}

Future<void> addCup(BuildContext context, FitnessStore store, String day) =>
    safeAction(context, () async {
      final entry = await store.addWater(day, store.settings.cup);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('已记 ${entry.amount} mL'),
          action: SnackBarAction(
            label: '撤销',
            onPressed: () =>
                safeAction(context, () => store.deleteWater(entry)),
          ),
        ),
      );
    });

class WaterPage extends StatelessWidget {
  const WaterPage(this.store, this.day, {super.key});
  final FitnessStore store;
  final String day;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('饮水记录'),
      actions: [
        IconButton(
          tooltip: '提醒设置',
          icon: const Icon(Icons.notifications_none),
          onPressed: () => openPage<void>(context, WaterSettingsPage(store)),
        ),
      ],
    ),
    body: ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final total = store.waterTotal(day);
        final waterTint = context.darkMode
            ? AppColors.waterDark
            : AppColors.waterLight;
        final waterInk = context.darkMode
            ? AppColors.waterDarkInk
            : AppColors.waterInk;
        return PageBody(
          children: [
            Surface(
              color: context.colors.surfaceContainerLow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconTile(
                    Icons.water_drop_outlined,
                    color: waterInk,
                    background: waterTint,
                  ),
                  const SizedBox(height: 10),
                  Text(dayLabel(DateTime.parse(day))),
                  Text(
                    '$total mL',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text('每日目标 ${store.settings.goal} mL'),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: (total / store.settings.goal).clamp(0.0, 1.0),
                      color: waterInk,
                      backgroundColor: waterTint,
                      minHeight: 7,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilledButton.icon(
                        onPressed: () => addCup(context, store, day),
                        icon: const Icon(Icons.add),
                        label: Text('${store.settings.cup} mL'),
                      ),
                      OutlinedButton(
                        onPressed: () async {
                          final value = await askAmount(
                            context,
                            '自定义饮水量',
                            '毫升',
                            whole: true,
                          );
                          if (context.mounted && value != null) {
                            await safeAction(context, () async {
                              await store.addWater(day, value.round());
                            });
                          }
                        },
                        child: const Text('自定义量'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SectionTitle('当天饮水'),
            if (total == 0)
              const EmptyPanel(
                Icons.water_drop_outlined,
                '还没有饮水记录',
                '点一下常用杯量即可记录。',
              ),
            for (final entry
                in store.water.where((v) => v.day == day).toList().reversed)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Surface(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.water_drop_outlined,
                      color: context.colors.primary,
                    ),
                    title: Text('${entry.amount} mL'),
                    trailing: IconButton(
                      tooltip: '删除饮水记录',
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () =>
                          safeAction(context, () => store.deleteWater(entry)),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

Future<double?> askAmount(
  BuildContext context,
  String title,
  String label, {
  bool whole = false,
  double? initial,
}) async {
  final form = GlobalKey<FormState>();
  var text = initial == null ? '' : number(initial);
  return showDialog<double>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Form(
        key: form,
        child: TextFormField(
          autofocus: true,
          initialValue: text,
          decoration: InputDecoration(labelText: label),
          keyboardType: TextInputType.numberWithOptions(decimal: !whole),
          onChanged: (v) => text = v,
          validator: (v) {
            final value = whole
                ? int.tryParse(v?.trim() ?? '')
                : decimal(v ?? '');
            return value == null || value <= 0 ? '请输入大于零的数值' : null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate())
              Navigator.pop(context, decimal(text));
          },
          child: const Text('保存'),
        ),
      ],
    ),
  );
}

class WaterSettingsPage extends StatefulWidget {
  const WaterSettingsPage(this.store, {super.key});
  final FitnessStore store;
  @override
  State<WaterSettingsPage> createState() => _WaterSettingsPageState();
}

class _WaterSettingsPageState extends State<WaterSettingsPage> {
  final form = GlobalKey<FormState>();
  late final current = widget.store.settings;
  late bool enabled = current.enabled;
  late int start = current.start, end = current.end;
  late bool fixedMode = current.fixed.isNotEmpty;
  late List<int> fixed = [...current.fixed];
  late String goal = '${current.goal}',
      cup = '${current.cup}',
      interval = '${current.interval}';
  bool busy = false;

  Future<int?> pickTime(int minute) async {
    final choice = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: minute ~/ 60, minute: minute % 60),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    return choice == null ? null : choice.hour * 60 + choice.minute;
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final goalValue = int.tryParse(goal.trim());
    final cupValue = int.tryParse(cup.trim());
    if (goalValue == null ||
        goalValue <= 0 ||
        cupValue == null ||
        cupValue <= 0) {
      message(context, '每日目标和常用杯量请输入正整数。');
      return;
    }
    if (enabled && fixedMode && fixed.isEmpty) {
      message(context, '请添加至少一个提醒时点。');
      return;
    }
    if (!fixedMode && start > end) {
      message(context, '结束时间应晚于开始时间。');
      return;
    }
    final intervalValue = fixedMode
        ? widget.store.settings.interval
        : int.tryParse(interval.trim());
    if (intervalValue == null || intervalValue < 5) {
      message(context, '最短间隔 5 分钟。');
      return;
    }
    setState(() => busy = true);
    await safeAction(context, () async {
      await widget.store.saveSettings(
        ReminderSettings(
          enabled: enabled,
          goal: goalValue,
          cup: cupValue,
          start: start,
          end: end,
          interval: intervalValue,
          fixed: fixedMode ? List<int>.unmodifiable(fixed) : const [],
        ),
      );
      if (mounted) message(context, '喝水设置已保存。');
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('喝水提醒')),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(18, 8, 18, 10),
        child: FilledButton(
          onPressed: busy ? null : save,
          child: const Text('保存喝水设置'),
        ),
      ),
      body: Form(
        key: form,
        child: PageBody(
          children: [
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('定时提醒'),
                    value: enabled,
                    onChanged: (value) => setState(() => enabled = value),
                  ),
                  const Text('当天达标后暂停剩余提醒，次日按计划继续。'),
                  ListenableBuilder(
                    listenable: widget.store,
                    builder: (context, _) {
                      final state = widget.store.reminderState;
                      final until = state.scheduledUntil;
                      if (state.failed) {
                        return const Text('暂时无法安排通知，请检查系统设置后再试。');
                      }
                      if (state.allowed == false &&
                          widget.store.settings.enabled) {
                        return const Text('系统未允许通知，仍可手动记水。');
                      }
                      if (until != null) {
                        return Text(
                          '已安排至 ${dayLabel(until)} ${clockText(until.hour * 60 + until.minute)}，重新打开 App 时续排。',
                        );
                      }
                      return const SizedBox.shrink();
                    },
                  ),
                ],
              ),
            ),
            const SectionTitle('每日目标'),
            Surface(
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: goal,
                      validator: positiveInt,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: '目标 mL'),
                      onChanged: (v) => goal = v,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      initialValue: cup,
                      validator: positiveInt,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: '常用杯量 mL'),
                      onChanged: (v) => cup = v,
                    ),
                  ),
                ],
              ),
            ),
            const SectionTitle('提醒时间'),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      ChoiceChip(
                        label: const Text('按间隔'),
                        selected: !fixedMode,
                        onSelected: (_) => setState(() => fixedMode = false),
                      ),
                      ChoiceChip(
                        label: const Text('自选时点'),
                        selected: fixedMode,
                        onSelected: (_) => setState(() => fixedMode = true),
                      ),
                    ],
                  ),
                  if (fixedMode) ...[
                    Wrap(
                      spacing: 7,
                      children: [
                        for (final time in (fixed..sort()))
                          InputChip(
                            label: Text(clockText(time)),
                            onDeleted: () => setState(() => fixed.remove(time)),
                          ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final value = await pickTime(600);
                        if (mounted && value != null && !fixed.contains(value))
                          setState(() => fixed.add(value));
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('添加时点'),
                    ),
                  ] else ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () async {
                              final value = await pickTime(start);
                              if (mounted && value != null)
                                setState(() => start = value);
                            },
                            child: Text('开始 ${clockText(start)}'),
                          ),
                        ),
                        Expanded(
                          child: TextButton(
                            onPressed: () async {
                              final value = await pickTime(end);
                              if (mounted && value != null)
                                setState(() => end = value);
                            },
                            child: Text('结束 ${clockText(end)}'),
                          ),
                        ),
                      ],
                    ),
                    TextFormField(
                      initialValue: interval,
                      validator: (v) {
                        final value = int.tryParse(v?.trim() ?? '');
                        return value == null || value < 5 ? '最短间隔 5 分钟' : null;
                      },
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: '间隔（分钟）'),
                      onChanged: (v) => interval = v,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WeightPage extends StatelessWidget {
  const WeightPage(this.store, this.day, {super.key});
  final FitnessStore store;
  final String day;

  Future<void> add(BuildContext context, [WeightEntry? old]) async {
    final kg = await askAmount(
      context,
      old == null ? '记录体重' : '修改体重',
      '公斤',
      initial: old?.kg,
    );
    if (context.mounted && kg != null)
      await safeAction(context, () => store.saveWeight(day, kg, existing: old));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('体重')),
    body: ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final trend = store.weightWeek(day);
        final values = trend.whereType<WeightEntry>().toList();
        final current = store.weightFor(day);
        final average = values.isEmpty
            ? null
            : values.fold(0.0, (v, w) => v + w.kg) / values.length;
        final daily = store.weights.where((w) => w.day == day).toList()
          ..sort((a, b) => b.at.compareTo(a.at));
        return PageBody(
          children: [
            Surface(
              color: context.colors.surfaceContainerLow,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const IconTile(Icons.monitor_weight_outlined),
                  const SizedBox(height: 10),
                  Text(dayLabel(DateTime.parse(day))),
                  Text(
                    current == null ? '— kg' : '${number(current.kg)} kg',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  Text(
                    average == null
                        ? '7 日均值待记录'
                        : '7 日均值 ${number(average)} kg · ${values.length} 天有记录',
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => add(context),
                    icon: const Icon(Icons.add),
                    label: const Text('记录体重'),
                  ),
                ],
              ),
            ),
            if (values.isNotEmpty) ...[
              const SectionTitle('近 7 日'),
              Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      label: '近 7 日体重图，缺测留空',
                      child: SizedBox(
                        height: 118,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _WeightTrend(
                            trend,
                            average!,
                            context.colors.primary,
                            context.colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          dayLabel(
                            DateTime.parse(
                              day,
                            ).subtract(const Duration(days: 6)),
                          ),
                        ),
                        Text(dayLabel(DateTime.parse(day))),
                      ],
                    ),
                    Text(
                      '圆点为当天最后一次测量，虚线为 7 日均值。',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
            const SectionTitle('当天测量'),
            if (daily.isEmpty) const Text('当天还没有测量。'),
            for (final entry in daily)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Surface(
                  onTap: () => add(context, entry),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${number(entry.kg)} kg',
                          style: context.type.titleMedium,
                        ),
                      ),
                      IconButton(
                        tooltip: '删除测量',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => safeAction(
                          context,
                          () => store.deleteWeight(entry.id),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _WeightTrend extends CustomPainter {
  _WeightTrend(this.entries, this.average, this.lineColor, this.guideColor);
  final List<WeightEntry?> entries;
  final double average;
  final Color lineColor, guideColor;
  @override
  void paint(Canvas canvas, Size size) {
    final all = entries.whereType<WeightEntry>().map((w) => w.kg);
    final low = all.reduce(math.min), high = all.reduce(math.max);
    double x(int index) => 8 + (size.width - 16) * index / 6;
    double y(double kg) =>
        12 + (size.height - 24) * (high + .2 - kg) / (high - low + .4);
    for (var start = 8.0; start < size.width - 8; start += 9) {
      canvas.drawLine(
        Offset(start, y(average)),
        Offset(math.min(start + 5, size.width - 8), y(average)),
        Paint()
          ..color = guideColor
          ..strokeWidth = 1,
      );
    }
    for (var index = 0; index < entries.length; index++) {
      final current = entries[index];
      if (current == null) continue;
      final point = Offset(x(index), y(current.kg));
      final previous = index > 0 ? entries[index - 1] : null;
      if (previous != null)
        canvas.drawLine(
          Offset(x(index - 1), y(previous.kg)),
          point,
          Paint()
            ..color = lineColor
            ..strokeWidth = 2,
        );
      canvas.drawCircle(point, 4, Paint()..color = lineColor);
    }
  }

  @override
  bool shouldRepaint(_WeightTrend oldDelegate) =>
      oldDelegate.entries != entries ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.guideColor != guideColor;
}
