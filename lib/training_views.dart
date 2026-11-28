import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'exercise_media.dart';
import 'exercise_views.dart';
import 'food_views.dart';
import 'models.dart';
import 'muscle_map.dart';
import 'pulldown_views.dart';
import 'store.dart';
import 'ui.dart';

final _launchingWorkoutRoutes = <ModalRoute<dynamic>>{};

Future<void> openTrainingReport(
  BuildContext context,
  FitnessStore store,
  String day,
) async {
  if (!isCurrentRoute(context) ||
      _launchingWorkoutRoutes.contains(ModalRoute.of(context))) {
    return;
  }
  await openPage<void>(context, ReportPage(store, day));
}

Future<void> openWorkoutEditor(
  BuildContext context,
  FitnessStore store,
  Workout workout, {
  String? reportDay,
}) async {
  if (!isCurrentRoute(context) ||
      _launchingWorkoutRoutes.contains(ModalRoute.of(context))) {
    return;
  }
  await openPage<void>(
    context,
    WorkoutEditor(store, workout.copy(), reportDay: reportDay),
  );
}

Future<void> launchWorkout(
  BuildContext context,
  FitnessStore store, {
  Plan? plan,
  ScheduledPlan? session,
  String? day,
  String? reportDay,
}) async {
  final route = ModalRoute.of(context);
  if (route == null ||
      !route.isCurrent ||
      !_launchingWorkoutRoutes.add(route)) {
    return;
  }
  try {
    await safeAction(context, () async {
      final workout = await store.start(plan: plan, session: session, day: day);
      if (context.mounted && route.isCurrent) {
        await openPage<void>(
          context,
          WorkoutEditor(store, workout, reportDay: reportDay),
        );
      }
    });
  } finally {
    _launchingWorkoutRoutes.remove(route);
  }
}

Future<void> _launchPlan(BuildContext context, FitnessStore store, Plan plan) =>
    launchWorkout(
      context,
      store,
      plan: plan,
      session: store
          .schedule(store.today)
          .where(
            (slot) => slot.plan.id == plan.id && !store.isComplete(slot.slot),
          )
          .firstOrNull,
    );

class TrainingPage extends StatelessWidget {
  const TrainingPage(this.store, {super.key});
  final FitnessStore store;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) => PageBody(
      children: [
        Semantics(
          header: true,
          child: Text('我的训练', style: context.type.headlineLarge),
        ),
        const SizedBox(height: AppSpace.lg),
        TrainingFeature(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${store.plans.length} 个计划',
                style: context.type.titleLarge?.copyWith(
                  color: TrainingFeature.ink(context),
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Text(
                '本周已完成 ${store.weekCount(store.today)} 场训练',
                style: context.type.bodyMedium?.copyWith(
                  color: TrainingFeature.muted(context),
                ),
              ),
              const SizedBox(height: AppSpace.lg),
              Wrap(
                spacing: AppSpace.sm,
                runSpacing: AppSpace.sm,
                children: [
                  FilledButton.icon(
                    style: TrainingFeature.actionStyle(context),
                    onPressed: () => openPage<void>(context, PlanEditor(store)),
                    icon: const Icon(Icons.add),
                    label: const Text('新建计划'),
                  ),
                  OutlinedButton.icon(
                    style: TrainingFeature.secondaryStyle(context),
                    onPressed: () => launchWorkout(context, store),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: const Text('自由训练'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpace.md),
        Surface(
          onTap: () => openPage<void>(context, ExerciseLibrary(store)),
          child: Row(
            children: [
              const IconTile(Icons.accessibility_new),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpace.xs,
                  children: [
                    Text('查看健身动作', style: context.type.titleMedium),
                    Text('动作示范、肌群图与动作要点', style: context.type.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
        if (store.drafts.isNotEmpty) ...[
          const SectionTitle('训练草稿'),
          for (final draft in store.drafts)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Surface(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const IconTile(Icons.edit_note),
                  title: Text(draft.name),
                  subtitle: Text(
                    '${dayLabel(DateTime.parse(draft.day))} · 已记 ${draft.completedGroups} 组',
                  ),
                  onTap: () => openWorkoutEditor(context, store, draft),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
            ),
        ],
        const SectionTitle('我的计划'),
        if (store.plans.isEmpty)
          const EmptyPanel(
            Icons.calendar_view_week,
            '还没有训练计划',
            '添加动作和目标组数，再选每周的训练日。',
          ),
        for (final plan in store.plans)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                    onTap: () => openPage<void>(
                      context,
                      _PlanDetailPage(store, plan.id),
                    ),
                    child: plan.targets.isEmpty
                        ? ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const IconTile(Icons.event_note),
                            title: Text(plan.name),
                            subtitle: Text(
                              [
                                if (plan.days.isNotEmpty)
                                  plan.days
                                      .map((day) => weekdays[day - 1])
                                      .join('、'),
                                '0 个动作',
                              ].join(' · '),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                          )
                        : ExerciseCardContent(
                            plan.targets.first.exercise,
                            grip: plan.targets.first.grip,
                            title: plan.name,
                            subtitle: [
                              if (plan.days.isNotEmpty)
                                plan.days
                                    .map((day) => weekdays[day - 1])
                                    .join('、'),
                              '${plan.targets.length} 个动作',
                            ].join(' · '),
                            trailing: const Icon(Icons.chevron_right),
                          ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _launchPlan(context, store, plan),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('按计划开练'),
                      ),
                      IconButton(
                        tooltip: '编辑${plan.name}',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => openPage<void>(
                          context,
                          PlanEditor(store, plan: plan),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class _PlanDetailPage extends StatelessWidget {
  const _PlanDetailPage(this.store, this.planId);

  final FitnessStore store;
  final String planId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final plan = store.plans.where((item) => item.id == planId).firstOrNull;
      if (plan == null) {
        return Scaffold(
          appBar: AppBar(title: const Text('计划详情')),
          body: const PageBody(children: [Text('该训练计划已删除。')]),
        );
      }
      final primary = plan.targets
          .expand((target) => target.exercise.primary)
          .toSet();
      final secondary =
          plan.targets.expand((target) => target.exercise.secondary).toSet()
            ..removeAll(primary);
      final textTheme = Theme.of(context).textTheme;
      return Scaffold(
        appBar: AppBar(title: const Text('计划详情')),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(18, 8, 18, 10),
          child: Row(
            spacing: 10,
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () async {
                    await openPage<void>(
                      context,
                      PlanEditor(store, plan: plan),
                    );
                    if (context.mounted &&
                        !store.plans.any((item) => item.id == planId)) {
                      Navigator.of(context).pop();
                    }
                  },
                  child: const Text('编辑计划'),
                ),
              ),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _launchPlan(context, store, plan),
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('开始训练'),
                ),
              ),
            ],
          ),
        ),
        body: PageBody(
          children: [
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(plan.name, style: textTheme.headlineMedium),
                  const SizedBox(height: 4),
                  Text(
                    plan.days.isEmpty
                        ? '自由安排'
                        : plan.days.map((day) => weekdays[day - 1]).join('、'),
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  const Divider(),
                  const SizedBox(height: 8),
                  Text('肌群分布', style: textTheme.titleMedium),
                  const SizedBox(height: 10),
                  MuscleMap(
                    primary: primary,
                    secondary: secondary,
                    compact: true,
                    primaryLabel:
                        plan.targets.any((target) => target.exercise.isStretch)
                        ? '主要部位'
                        : '主要训练',
                  ),
                ],
              ),
            ),
            SectionTitle(
              '训练动作',
              trailing: Text(
                '${plan.targets.length} 个动作',
                style: textTheme.bodySmall,
              ),
            ),
            for (final target in plan.targets)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Surface(
                  padding: ExerciseCardContent.padding,
                  onTap: () => openPage<void>(
                    context,
                    ExerciseDetail(
                      store,
                      target.exercise,
                      initialGrip: target.plannedGrip,
                    ),
                  ),
                  child: ExerciseCardContent(
                    target.exercise,
                    grip: target.plannedGrip,
                    subtitle: _planTargetLabel(target),
                    trailing: Icon(
                      Icons.chevron_right,
                      color: context.colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

String _planTargetLabel(Target target) {
  final type = target.exercise.measure;
  if (!type.hasLoad) return target.label;
  final load = target.load;
  final weight = type == Measure.assist ? '辅助重量' : '配重';
  return [
    if (target.exercise.supportsGrip) target.plannedGrip.label,
    load == null ? '未设$weight' : '$weight ${number(load)} kg',
    '${target.amount} 次',
    '${target.sets} 组',
  ].join(' · ');
}

class _TargetForm {
  _TargetForm(Target value)
    : exercise = value.exercise,
      sets = '${value.sets}',
      amount =
          '${value.exercise.measure == Measure.cardio ? value.amount ~/ 60 : value.amount}',
      load = value.load == null ? '' : number(value.load!),
      grip = value.plannedGrip;
  final Exercise exercise;
  String sets, amount, load;
  OverhandPulldownGrip grip;

  static String? validateSets(String? value) {
    final count = int.tryParse(value?.trim() ?? '');
    return count == null || count < 1 || count > 99 ? '1–99' : null;
  }

  static String? validateLoad(String? value) {
    if ((value ?? '').trim().isEmpty) return null;
    final kg = decimal(value!);
    return kg == null || kg < 0 ? '重量无效' : null;
  }

  bool get isValid =>
      (exercise.measure == Measure.cardio || validateSets(sets) == null) &&
      positiveInt(amount) == null &&
      (!exercise.measure.hasLoad || validateLoad(load) == null);

  Target value() => Target(
    exercise,
    sets: exercise.measure == Measure.cardio ? 1 : int.parse(sets.trim()),
    amount:
        int.parse(amount.trim()) *
        (exercise.measure == Measure.cardio ? 60 : 1),
    load: decimal(load),
    grip: exercise.supportsGrip ? grip : null,
  );
}

class PlanEditor extends StatefulWidget {
  const PlanEditor(this.store, {super.key, this.plan});
  final FitnessStore store;
  final Plan? plan;
  @override
  State<PlanEditor> createState() => _PlanEditorState();
}

class _PlanEditorState extends State<PlanEditor> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.plan?.name ?? '');
  late final days = {...?widget.plan?.days};
  late final targets = [
    for (final item in widget.plan?.targets ?? <Target>[]) _TargetForm(item),
  ];
  bool busy = false;

  static String? _validateName(String? value) =>
      (value ?? '').trim().isEmpty ? '请输入计划名称' : null;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> add() async {
    final selection = await openPage<ExerciseSelection>(
      context,
      ExerciseLibrary(widget.store, pick: true),
    );
    if (!mounted || selection == null) return;
    final exercise = selection.exercise;
    setState(
      () => targets.add(
        _TargetForm(
          Target(
            exercise,
            sets: exercise.measure == Measure.cardio ? 1 : 3,
            amount: exercise.measure == Measure.cardio
                ? 1200
                : exercise.measure == Measure.time
                ? 30
                : 10,
            grip: selection.grip,
          ),
        ),
      ),
    );
  }

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final nameError = _validateName(name.text);
    if (nameError != null) {
      message(context, nameError);
      return;
    }
    if (targets.isEmpty) {
      message(context, '请先添加至少一个动作。');
      return;
    }
    final invalid = targets.where((target) => !target.isValid).firstOrNull;
    if (invalid != null) {
      message(context, '请检查「${invalid.exercise.name}」的组数、次数、时长或配重。');
      return;
    }
    setState(() => busy = true);
    await safeAction(context, () async {
      await widget.store.savePlan(
        Plan(
          widget.plan?.id ?? widget.store.newId(),
          name.text.trim(),
          days.toList()..sort(),
          targets.map((v) => v.value()).toList(),
        ),
      );
      if (mounted) Navigator.pop(context);
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.plan == null ? '新建计划' : '编辑计划'),
      actions: [
        if (widget.plan != null)
          IconButton(
            tooltip: '删除计划',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              if (!await confirm(
                    context,
                    '删除这个计划？',
                    '已保存的训练记录仍可在日报中查看。',
                    '删除',
                  ) ||
                  !context.mounted)
                return;
              await safeAction(context, () async {
                await widget.store.deletePlan(widget.plan!.id);
                if (context.mounted) Navigator.pop(context);
              });
            },
          ),
      ],
    ),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(18, 8, 18, 10),
      child: FilledButton(
        key: const ValueKey('save-plan'),
        onPressed: busy ? null : save,
        child: const Text('保存计划'),
      ),
    ),
    body: Form(
      key: form,
      child: PageBody(
        children: [
          TextFormField(
            key: const ValueKey('plan-name'),
            controller: name,
            maxLength: 50,
            decoration: const InputDecoration(
              labelText: '计划名称',
              hintText: '例如 背部训练',
            ),
            validator: _validateName,
          ),
          const SectionTitle('每周训练日'),
          Wrap(
            spacing: 7,
            children: [
              for (var i = 1; i <= 7; i++)
                FilterChip(
                  label: Text(weekdays[i - 1]),
                  selected: days.contains(i),
                  onSelected: (selected) => setState(() {
                    if (selected) {
                      days.add(i);
                    } else {
                      days.remove(i);
                    }
                  }),
                ),
            ],
          ),
          SectionTitle(
            '动作与目标',
            trailing: TextButton.icon(
              onPressed: add,
              icon: const Icon(Icons.add),
              label: const Text('添加动作'),
            ),
          ),
          if (targets.isEmpty)
            Surface(
              onTap: add,
              child: const Row(
                children: [
                  IconTile(Icons.playlist_add),
                  SizedBox(width: 12),
                  Expanded(child: Text('从动作库搜索或新建动作')),
                  Icon(Icons.chevron_right),
                ],
              ),
            ),
          for (var index = 0; index < targets.length; index++)
            _target(context, index),
        ],
      ),
    ),
  );

  Widget _target(BuildContext context, int index) {
    final target = targets[index];
    final type = target.exercise.measure;
    return Padding(
      key: ObjectKey(target),
      padding: const EdgeInsets.only(bottom: 9),
      child: Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExerciseCardContent(
              target.exercise,
              grip: target.grip,
              title: '${index + 1}. ${target.exercise.name}',
              subtitle: target.exercise.metadata,
              details: [
                Wrap(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: '上移',
                      onPressed: index == 0
                          ? null
                          : () => setState(() {
                              targets.removeAt(index);
                              targets.insert(index - 1, target);
                            }),
                      icon: const Icon(Icons.arrow_upward, size: 19),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: '移除动作',
                      icon: const Icon(Icons.close, size: 19),
                      onPressed: () => setState(() => targets.removeAt(index)),
                    ),
                  ],
                ),
              ],
            ),
            if (target.exercise.supportsGrip) ...[
              Text('计划握距', style: Theme.of(context).textTheme.bodySmall),
              GripPicker(
                selected: target.grip,
                onChanged: (grip) => setState(() => target.grip = grip),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (type != Measure.cardio) ...[
                  Expanded(
                    child: TextFormField(
                      initialValue: target.sets,
                      decoration: const InputDecoration(labelText: '目标组数'),
                      keyboardType: TextInputType.number,
                      onChanged: (v) => target.sets = v,
                      validator: _TargetForm.validateSets,
                    ),
                  ),
                  const SizedBox(width: 7),
                ],
                Expanded(
                  child: TextFormField(
                    initialValue: target.amount,
                    decoration: InputDecoration(
                      labelText: type == Measure.cardio
                          ? '分钟'
                          : type.isTimed
                          ? '每组秒数'
                          : '每组次数',
                    ),
                    keyboardType: TextInputType.number,
                    onChanged: (v) => target.amount = v,
                    validator: positiveInt,
                  ),
                ),
                if (type.hasLoad) ...[
                  const SizedBox(width: 7),
                  Expanded(
                    child: TextFormField(
                      initialValue: target.load,
                      decoration: InputDecoration(labelText: type.loadLabel),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (v) => target.load = v,
                      validator: _TargetForm.validateLoad,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class WorkoutEditor extends StatefulWidget {
  const WorkoutEditor(this.store, this.workout, {this.reportDay, super.key});
  final FitnessStore store;
  final Workout workout;
  final String? reportDay;

  @override
  State<WorkoutEditor> createState() => _WorkoutEditorState();
}

class _WorkoutEditorState extends State<WorkoutEditor> {
  late final workout = widget.workout;
  late final editing = workout.savedAt != null;
  late final name = TextEditingController(text: workout.name);
  late final activeEnergy = TextEditingController(
    text: workout.activeCalories == null ? '' : number(workout.activeCalories!),
  );
  late final strengthTime = TextEditingController(
    text: workout.strengthMinutes == null
        ? ''
        : number(workout.strengthMinutes!),
  );
  bool busy = false;
  bool writeFailed = false;
  Future<void> drafts = Future.value();
  final inputRevisions = <String, int>{};

  @override
  void dispose() {
    name.dispose();
    activeEnergy.dispose();
    strengthTime.dispose();
    super.dispose();
  }

  void persistDraft() {
    if (editing) return;
    final snapshot = workout.copy();
    drafts = drafts
        .then((_) => widget.store.saveWorkout(snapshot))
        .then(
          (_) {
            if (mounted && writeFailed) setState(() => writeFailed = false);
          },
          onError: (Object error, StackTrace stack) {
            debugPrint('Draft write failed: $error\n$stack');
            if (mounted && !writeFailed) setState(() => writeFailed = true);
          },
        );
  }

  Future<void> add() async {
    if (busy || !isCurrentRoute(context)) return;
    final selection = await openPage<ExerciseSelection>(
      context,
      ExerciseLibrary(widget.store, pick: true),
    );
    if (!mounted || selection == null) return;
    final exercise = selection.exercise;
    setState(
      () => workout.exercises.add(
        widget.store.addTarget(
          Target(
            exercise,
            sets: 1,
            amount: exercise.measure == Measure.cardio
                ? 1200
                : exercise.measure == Measure.time
                ? 30
                : 10,
            grip: selection.grip,
          ),
        ),
      ),
    );
    persistDraft();
  }

  Future<void> save() async {
    if (busy || !isCurrentRoute(context)) return;
    if (workout.exercises.any(
      (item) =>
          item.sets.any((set) => set.done && !set.valid(item.exercise.measure)),
    )) {
      message(context, '请更正已完成组的重量、次数或时长后再保存。');
      return;
    }
    if (!workout.hasResults) {
      message(context, '请先完成至少一组或一条有氧记录。');
      return;
    }
    final measured = decimal(activeEnergy.text);
    final minutes = decimal(strengthTime.text);
    if ((activeEnergy.text.trim().isNotEmpty &&
            (measured == null || measured < 0)) ||
        (measured == null &&
            strengthTime.text.trim().isNotEmpty &&
            (minutes == null || minutes <= 0))) {
      message(context, '请检查活动热量或实练时长。');
      return;
    }
    setState(() => busy = true);
    FocusScope.of(context).unfocus();
    var saved = false;
    await safeAction(context, () async {
      await drafts;
      final completed = workout.copy()
        ..savedAt = workout.savedAt ?? widget.store.now();
      completed.name = name.text.trim().isEmpty ? '自由训练' : name.text.trim();
      await widget.store.saveWorkout(completed);
      saved = true;
      if (!mounted) return;
      if (widget.reportDay == completed.day ||
          (editing && widget.reportDay == null)) {
        Navigator.pop(context);
      } else {
        unawaited(
          Navigator.pushReplacement(
            context,
            MaterialPageRoute<void>(
              builder: (_) => ReportPage(widget.store, completed.day),
            ),
          ),
        );
      }
    });
    if (mounted && !saved) setState(() => busy = false);
  }

  Future<void> delete() async {
    if (busy) return;
    final confirmed = await confirm(
      context,
      editing ? '删除这场训练？' : '丢弃这份草稿？',
      editing ? '训练日报和饮食热量会重新汇总。' : '草稿中填写的组记录会被删除。',
      '删除',
    );
    if (!confirmed || !mounted || busy || !isCurrentRoute(context)) return;
    setState(() => busy = true);
    var deleted = false;
    await safeAction(context, () async {
      await drafts;
      await widget.store.deleteWorkout(workout.id);
      deleted = true;
      if (mounted) Navigator.pop(context);
    });
    if (mounted && !deleted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final totalGroups = workout.exercises
        .where((item) => item.exercise.measure != Measure.cardio)
        .fold(0, (count, item) => count + item.sets.length);
    final completed = workout.completedGroups;
    final editor = Scaffold(
      appBar: AppBar(
        title: Text(editing ? '编辑训练' : '记录训练'),
        actions: [
          IconButton(
            tooltip: editing ? '删除训练' : '丢弃草稿',
            icon: const Icon(Icons.delete_outline),
            onPressed: busy ? null : delete,
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: context.colors.surface,
        child: SafeArea(
          minimum: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.page,
            AppSpace.sm,
            AppSpace.page,
            AppSpace.md,
          ).resolve(Directionality.of(context)),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppSpace.pageWidth - 2 * AppSpace.page,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const ValueKey('save-workout'),
                  onPressed: busy ? null : save,
                  icon: busy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_circle_outline),
                  label: Text(
                    busy
                        ? '正在保存…'
                        : editing
                        ? '保存修改'
                        : '保存训练 · $completed 组',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: AbsorbPointer(
        absorbing: busy,
        child: PageBody(
          children: [
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    controller: name,
                    decoration: const InputDecoration(labelText: '训练名称'),
                    onChanged: (v) {
                      workout.name = v;
                      persistDraft();
                    },
                  ),
                  TextButton.icon(
                    icon: const Icon(Icons.calendar_today_outlined),
                    label: Text(dayLabel(DateTime.parse(workout.day))),
                    onPressed: workout.slot != null
                        ? null
                        : () async {
                            final date = await chooseDay(
                              context,
                              widget.store,
                              initial: DateTime.parse(workout.day),
                            );
                            if (mounted && date != null) {
                              setState(() => workout.day = dayKey(date));
                              persistDraft();
                            }
                          },
                  ),
                ],
              ),
            ),
            if (writeFailed)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('草稿暂未保存，可以继续编辑后重试。'),
              ),
            if (totalGroups > 0) ...[
              const SizedBox(height: AppSpace.md),
              Surface(
                color: context.colors.surfaceContainerLow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('训练进度', style: context.type.titleMedium),
                    Text(
                      '已完成 $completed / $totalGroups 组',
                      style: context.type.bodySmall,
                    ),
                    const SizedBox(height: AppSpace.sm),
                    LinearProgressIndicator(
                      value: completed / totalGroups,
                      borderRadius: BorderRadius.circular(AppRadius.control),
                      minHeight: 6,
                      semanticsLabel: '训练进度',
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpace.md),
            Surface(
              padding: EdgeInsets.zero,
              child: ExpansionTile(
                key: const PageStorageKey('workout-energy-fields'),
                shape: const Border(),
                collapsedShape: const Border(),
                leading: const Icon(Icons.local_fire_department_outlined),
                title: const Text('运动消耗'),
                subtitle: const Text('填写活动热量或力量实练时长'),
                initiallyExpanded:
                    workout.activeCalories != null ||
                    workout.strengthMinutes != null,
                childrenPadding: const EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.sm,
                  AppSpace.lg,
                  AppSpace.lg,
                ),
                children: [
                  TextField(
                    key: const ValueKey('workout-energy'),
                    controller: activeEnergy,
                    decoration: const InputDecoration(
                      labelText: '本场活动热量（选填）',
                      suffixText: '千卡',
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (text) {
                      workout.activeCalories = decimal(text);
                      setState(() {});
                      persistDraft();
                    },
                  ),
                  if (workout.activeCalories == null &&
                      workout.exercises.any(
                        (item) =>
                            !item.exercise.isStretch &&
                            item.exercise.measure != Measure.cardio,
                      )) ...[
                    const SizedBox(height: AppSpace.md),
                    TextField(
                      controller: strengthTime,
                      decoration: const InputDecoration(
                        labelText: '力量训练实练时长（选填）',
                        suffixText: '分钟',
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (text) {
                        workout.strengthMinutes = decimal(text);
                        persistDraft();
                      },
                    ),
                  ],
                  const SizedBox(height: AppSpace.sm),
                  Text(
                    '有手表记录时可填写整场的活动热量。力量时长含正常组间休息，去掉有氧和拉伸时间。',
                    style: context.type.bodySmall,
                  ),
                ],
              ),
            ),
            SectionTitle(
              '逐组记录',
              trailing: TextButton.icon(
                onPressed: add,
                icon: const Icon(Icons.add),
                label: const Text('添加动作'),
              ),
            ),
            if (workout.exercises.isEmpty)
              EmptyPanel(
                Icons.fitness_center,
                '加入今天要练的动作',
                '搜索内置动作，也可以新建你常练的动作。',
                action: OutlinedButton.icon(
                  onPressed: add,
                  icon: const Icon(Icons.add),
                  label: const Text('搜索动作'),
                ),
              ),
            for (final item in workout.exercises) _exercise(context, item),
          ],
        ),
      ),
    );
    return PopScope(canPop: !busy, child: editor);
  }

  Widget _exercise(BuildContext context, LoggedExercise item) {
    final hasGrip = item.exercise.supportsGrip;
    final previous = widget.store.lastSets(
      item.exercise,
      workout,
      grip: hasGrip ? item.defaultGrip : null,
    );
    final type = item.exercise.measure;
    return Padding(
      key: ValueKey(item.id),
      padding: const EdgeInsets.only(bottom: 12),
      child: Surface(
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExerciseCardContent(
              item.exercise,
              grip: item.defaultGrip,
              subtitle:
                  '目标 ${hasGrip ? '${item.target.plannedGrip.label} · ' : ''}${item.target.label}${type.hasLoad ? ' · ${item.exercise.loadHint}' : ''}',
              details: [
                Wrap(
                  children: [
                    IconButton(
                      tooltip: '动作要点',
                      icon: const Icon(Icons.info_outline),
                      onPressed: () => openPage<void>(
                        context,
                        ExerciseDetail(
                          widget.store,
                          item.exercise,
                          initialGrip: item.defaultGrip,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '移除此动作',
                      icon: const Icon(Icons.close),
                      onPressed: () async {
                        if (item.completed.isNotEmpty &&
                            !await confirm(
                              context,
                              '移除这个动作？',
                              '该动作的已填组记录会一并移除。',
                              '移除',
                            ))
                          return;
                        if (!mounted) return;
                        setState(() => workout.exercises.remove(item));
                        persistDraft();
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppSpace.sm),
            if (hasGrip) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '未完成组的握距',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => openPage<void>(
                      context,
                      PulldownHistoryPage(
                        widget.store,
                        item.exercise,
                        initialGrip: item.defaultGrip,
                      ),
                    ),
                    icon: const Icon(Icons.history, size: 18),
                    label: const Text('配重历史'),
                  ),
                ],
              ),
              GripPicker(
                selected: item.defaultGrip,
                onChanged: (grip) {
                  setState(() {
                    item.sessionGrip = grip;
                    for (final set in item.sets.where((set) => !set.done)) {
                      set.grip = grip;
                    }
                  });
                  persistDraft();
                },
              ),
            ],
            if (previous.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '上次${hasGrip ? ' ${item.defaultGrip.label}' : ''}  ${previous.map((v) => v.display(type)).join(' · ')}',
                  style: TextStyle(color: context.colors.primary),
                ),
              ),
            const SizedBox(height: 8),
            for (var i = 0; i < item.sets.length; i++) _set(item, i),
            if (type != Measure.cardio)
              TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('添加一组'),
                onPressed: () {
                  final last = item.sets.lastOrNull;
                  setState(
                    () => item.sets.add(
                      SetEntry(
                        widget.store.newId(),
                        load: last?.load ?? item.target.load,
                        amount: last?.amount ?? item.target.amount,
                        grip: hasGrip ? item.defaultGrip : null,
                      ),
                    ),
                  );
                  persistDraft();
                },
              ),
          ],
        ),
      ),
    );
  }

  Widget _set(LoggedExercise item, int i) {
    final value = item.sets[i];
    final type = item.exercise.measure;
    final label = type == Measure.cardio
        ? '分钟'
        : type == Measure.time
        ? '秒'
        : '次数';
    final compact =
        MediaQuery.textScalerOf(context).scale(14) > 19 ||
        MediaQuery.sizeOf(context).width < 360;
    final fields = Row(
      children: [
        if (type.hasLoad) ...[
          Expanded(
            child: _field(
              value,
              'load',
              type.loadLabel,
              value.load == null ? '' : number(value.load!),
              (text) => value.load = decimal(text),
            ),
          ),
          const SizedBox(width: AppSpace.sm),
        ],
        Expanded(
          child: _field(
            value,
            'amount',
            label,
            value.amount == null
                ? ''
                : type == Measure.cardio
                ? number(value.amount! / 60)
                : '${value.amount}',
            (text) => value.amount = type == Measure.cardio
                ? ((decimal(text) ?? 0) * 60).round()
                : int.tryParse(text.trim()),
          ),
        ),
        if (type == Measure.cardio) ...[
          const SizedBox(width: AppSpace.sm),
          Expanded(
            child: _field(
              value,
              'distance',
              '公里（选填）',
              value.distance == null ? '' : number(value.distance!),
              (text) {
                final km = decimal(text);
                value.distance = km != null && km >= 0 ? km : null;
              },
            ),
          ),
        ],
      ],
    );
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          style: value.done
              ? IconButton.styleFrom(
                  backgroundColor: context.colors.primary,
                  foregroundColor: context.colors.onPrimary,
                )
              : null,
          tooltip: value.done ? '取消完成本组' : '完成本组',
          icon: Icon(value.done ? Icons.check_circle : Icons.check, size: 21),
          onPressed: () {
            if (!value.done && !value.valid(type)) {
              message(context, '请填写有效的重量、次数或时长。');
              return;
            }
            setState(() {
              value.done = !value.done;
              if (value.done && item.exercise.supportsGrip)
                value.grip ??= item.defaultGrip;
            });
            persistDraft();
          },
        ),
        PopupMenuButton<Object>(
          tooltip: '组记录选项',
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.more_vert, size: 19),
          onSelected: (option) {
            setState(() {
              if (option is OverhandPulldownGrip) {
                value.grip = option;
              } else if (option == 'remove') {
                item.sets.removeAt(i);
              } else if (option == 'copy' && i > 0) {
                final last = item.sets[i - 1];
                value.load = last.load;
                value.amount = last.amount;
                value.grip = last.grip ?? value.grip;
                inputRevisions.update(
                  value.id,
                  (n) => n + 1,
                  ifAbsent: () => 1,
                );
              }
            });
            persistDraft();
          },
          itemBuilder: (_) => [
            if (item.exercise.supportsGrip)
              for (final grip in OverhandPulldownGrip.values)
                PopupMenuItem(value: grip, child: Text('本组改为${grip.label}')),
            if (i > 0) const PopupMenuItem(value: 'copy', child: Text('沿用上一组')),
            const PopupMenuItem(value: 'remove', child: Text('删除本组')),
          ],
        ),
      ],
    );
    final grip =
        value.grip?.label ?? (value.done ? '未记录握距' : item.defaultGrip.label);
    final setLabel = type == Measure.cardio
        ? '第 ${i + 1} 条'
        : '第 ${i + 1} 组${item.exercise.supportsGrip ? ' · $grip' : ''}';
    return Padding(
      key: ValueKey(value.id),
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: Material(
        color: value.done
            ? context.colors.primaryContainer
            : context.colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.control),
          side: BorderSide(color: context.colors.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpace.sm,
            AppSpace.sm,
            AppSpace.xs,
            AppSpace.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(setLabel, style: context.type.bodySmall),
              const SizedBox(height: AppSpace.xs),
              if (compact) ...[
                fields,
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: actions,
                ),
              ] else
                Row(
                  children: [
                    Expanded(child: fields),
                    const SizedBox(width: AppSpace.xs),
                    actions,
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    SetEntry value,
    String name,
    String label,
    String text,
    void Function(String) update,
  ) => TextFormField(
    key: ValueKey('${value.id}/$name/${inputRevisions[value.id] ?? 0}'),
    initialValue: text,
    decoration: InputDecoration(
      labelText: label,
      contentPadding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
    ),
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    onChanged: (text) {
      update(text);
      if (value.done) setState(() {});
      persistDraft();
    },
  );
}

Future<DateTime?> chooseDay(
  BuildContext context,
  FitnessStore store, {
  DateTime? initial,
  bool future = false,
}) {
  final today = dateOnly(store.now());
  final earliest = future ? today : DateTime(2000);
  final last = future ? DateTime(today.year + 2, 12, 31) : today;
  final suggested = initial ?? today;
  return showDatePicker(
    context: context,
    initialDate: suggested.isBefore(earliest)
        ? earliest
        : suggested.isAfter(last)
        ? last
        : suggested,
    firstDate: earliest,
    lastDate: last,
  );
}

class ReportPage extends StatelessWidget {
  const ReportPage(this.store, this.day, {super.key});
  final FitnessStore store;
  final String day;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('训练日报')),
    body: ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final report = store.report(day);
        final energy = store.workoutEnergyFor(report);
        final date = DateTime.parse(day);
        return PageBody(
          children: [
            Text(
              '${date.year} 年 ${dayLabel(date)}',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 14),
            if (report.sessions.isEmpty)
              const EmptyPanel(Icons.event_note, '这一天没有训练记录', '补记后会生成当天的日报。')
            else ...[
              Surface(
                child: StatStrip([
                  ('${report.sessions.length}', '训练场次'),
                  ('${report.groupCount}', '完成组数'),
                  ('${report.exerciseCount}', '练过的动作'),
                ]),
              ),
              if (report.recordedSeconds > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '已记录动作时长 ${report.recordedSeconds ~/ 60} 分 ${report.recordedSeconds % 60} 秒',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              const SizedBox(height: AppSpace.md),
              Surface(
                color: context.colors.primaryContainer,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const IconTile(Icons.local_fire_department_outlined),
                  title: Text(
                    energy.calories == null
                        ? '运动消耗待补充'
                        : '活动消耗约 ${number(energy.calories!)} 千卡',
                  ),
                  subtitle: Text(
                    energy.incompleteCount == 0
                        ? '查看当天饮食和热量收支'
                        : '${energy.incompleteCount} 场消耗不完整 · 查看当天饮食',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    if (!isCurrentRoute(context)) return;
                    openPage<void>(
                      context,
                      FoodPage(store, day, fromReport: true),
                    );
                  },
                ),
              ),
              const SectionTitle('训练明细'),
              for (final session in report.sessions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Surface(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                session.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            IconButton(
                              tooltip: '编辑记录',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => openWorkoutEditor(
                                context,
                                store,
                                session,
                                reportDay: day,
                              ),
                            ),
                          ],
                        ),
                        if (energy.sessions[session.id]
                            case final sessionEnergy?)
                          Text(
                            [
                              if (sessionEnergy.calories != null)
                                '${session.activeCalories == null ? '估算' : '已填'}活动热量 ${number(sessionEnergy.calories!.round())} 千卡',
                              if (sessionEnergy.incomplete) '可在编辑中补填活动热量',
                            ].join(' · '),
                            style: context.type.bodySmall,
                          ),
                        if (session.completedGroups > 0)
                          Text(
                            '${session.completedGroups} 组已完成',
                            style: TextStyle(color: context.colors.primary),
                          ),
                        for (final item in session.exercises.where(
                          (e) => e.completed.isNotEmpty,
                        )) ...[
                          const Divider(),
                          ExerciseCardContent(
                            item.exercise,
                            grip: item.completed
                                .map((set) => set.grip)
                                .toSet()
                                .singleOrNull,
                            subtitle: item.exercise.measure.hasLoad
                                ? item.exercise.loadHint
                                : null,
                            details: [
                              for (final (index, set) in item.completed.indexed)
                                SizedBox(
                                  width: double.infinity,
                                  child: Wrap(
                                    spacing: AppSpace.sm,
                                    runSpacing: AppSpace.xs,
                                    alignment: WrapAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        item.exercise.measure == Measure.cardio
                                            ? '有氧记录${index == 0 ? '' : ' ${index + 1}'}'
                                            : '第 ${item.sets.indexOf(set) + 1} 组${item.exercise.supportsGrip ? ' · ${set.grip?.label ?? '未记录握距'}' : ''}',
                                        style: context.type.bodySmall,
                                      ),
                                      Text(
                                        set.display(item.exercise.measure),
                                        style: context.type.bodySmall?.copyWith(
                                          color: context.colors.onSurface,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
            OutlinedButton.icon(
              onPressed: () =>
                  launchWorkout(context, store, day: day, reportDay: day),
              icon: const Icon(Icons.add),
              label: const Text('补记训练'),
            ),
          ],
        );
      },
    ),
  );
}
