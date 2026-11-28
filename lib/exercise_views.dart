import 'package:material_ui/material_ui.dart';

import 'catalog.dart';
import 'exercise_media.dart';
import 'models.dart';
import 'movement_palette.dart';
import 'muscle_map.dart';
import 'pulldown_views.dart';
import 'store.dart';
import 'ui.dart';

typedef ExerciseSelection = ({Exercise exercise, OverhandPulldownGrip? grip});

class ExerciseLibrary extends StatefulWidget {
  const ExerciseLibrary(this.store, {super.key, this.pick = false});
  final FitnessStore store;
  final bool pick;

  @override
  State<ExerciseLibrary> createState() => _ExerciseLibraryState();
}

class _ExerciseLibraryState extends State<ExerciseLibrary> {
  final query = TextEditingController();
  String? area, equipment;
  bool includeSecondary = false;
  bool onlyStretch = false;

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> create() async {
    final exercise = await openPage<Exercise>(
      context,
      CustomExercisePage(widget.store, seed: query.text.trim()),
    );
    if (!mounted || exercise == null) return;
    if (widget.pick) {
      Navigator.pop<ExerciseSelection>(context, (
        exercise: exercise,
        grip: null,
      ));
    } else {
      query.clear();
      setState(() {
        area = null;
        equipment = null;
        onlyStretch = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.pick ? '添加动作' : '动作库'),
      actions: [
        IconButton(
          onPressed: create,
          tooltip: '新建自定义动作',
          icon: const Icon(Icons.add),
        ),
      ],
    ),
    body: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final exercises = widget.store.exercises;
        final gear =
            exercises
                .map((v) => v.equipment)
                .where((v) => v.isNotEmpty)
                .toSet()
                .toList()
              ..sort();
        final shown = exercises
            .where(
              (e) =>
                  (!onlyStretch || e.isStretch) &&
                  e.matches(query.text, area, equipment, includeSecondary),
            )
            .toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpace.page,
                AppSpace.sm,
                AppSpace.page,
                AppSpace.sm,
              ),
              child: TextField(
                key: const ValueKey('exercise-search'),
                controller: query,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: '搜索名称或别名',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: query.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: '清除搜索',
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            query.clear();
                            setState(() {});
                          },
                        ),
                ),
              ),
            ),
            SizedBox(
              height: (MediaQuery.textScalerOf(context).scale(14) + 34)
                  .clamp(AppSpace.target, 80)
                  .toDouble(),
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: AppSpace.sm),
                    child: FilterChip(
                      label: const Text('仅拉伸'),
                      selected: onlyStretch,
                      onSelected: (value) =>
                          setState(() => onlyStretch = value),
                    ),
                  ),
                  for (final part in <String?>[null, ...bodyAreas])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                        end: AppSpace.sm,
                      ),
                      child: ChoiceChip(
                        label: Text(part ?? '全部'),
                        selected: area == part,
                        onSelected: (_) => setState(() => area = part),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: Row(
                children: [
                  Expanded(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: equipment ?? '',
                      items: [
                        const DropdownMenuItem(value: '', child: Text('全部器械')),
                        for (final name in gear)
                          DropdownMenuItem(value: name, child: Text(name)),
                      ],
                      onChanged: (value) => setState(
                        () => equipment = value == '' ? null : value,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilterChip(
                    label: const Text('含协同肌群'),
                    selected: includeSecondary,
                    onSelected: (value) =>
                        setState(() => includeSecondary = value),
                  ),
                ],
              ),
            ),
            Expanded(
              child: shown.isEmpty
                  ? PageBody(
                      children: [
                        EmptyPanel(
                          Icons.search_off,
                          '没有匹配动作',
                          '可以调整筛选，或把这个动作加入自己的动作库。',
                          action: FilledButton.icon(
                            onPressed: create,
                            icon: const Icon(Icons.add),
                            label: const Text('新建自定义动作'),
                          ),
                        ),
                        if (area != null || equipment != null || onlyStretch)
                          TextButton(
                            onPressed: () => setState(() {
                              area = null;
                              equipment = null;
                              onlyStretch = false;
                            }),
                            child: const Text('清除筛选'),
                          ),
                      ],
                    )
                  : ListView.separated(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpace.page,
                        AppSpace.sm,
                        AppSpace.page,
                        AppSpace.xl,
                      ),
                      itemBuilder: (context, index) {
                        final item = shown[index];
                        return Surface(
                          padding: ExerciseCardContent.padding,
                          onTap: () async {
                            final picked = await openPage<ExerciseSelection>(
                              context,
                              ExerciseDetail(
                                widget.store,
                                item,
                                pick: widget.pick,
                              ),
                            );
                            if (context.mounted &&
                                widget.pick &&
                                picked != null) {
                              Navigator.pop(context, picked);
                            }
                          },
                          child: ExerciseCardContent(
                            item,
                            subtitle: [
                              if (!item.builtIn) '自定义',
                              item.metadata,
                            ].where((text) => text.isNotEmpty).join(' · '),
                            trailing: widget.pick
                                ? IconButton(
                                    tooltip: '添加${item.name}',
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () =>
                                        Navigator.pop<ExerciseSelection>(
                                          context,
                                          (exercise: item, grip: null),
                                        ),
                                  )
                                : Icon(
                                    Icons.chevron_right,
                                    color: context.colors.onSurfaceVariant,
                                  ),
                          ),
                        );
                      },
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemCount: shown.length,
                    ),
            ),
          ],
        );
      },
    ),
  );
}

class ExerciseDetail extends StatefulWidget {
  const ExerciseDetail(
    this.store,
    this.exercise, {
    super.key,
    this.pick = false,
    this.initialGrip = OverhandPulldownGrip.wide,
  });
  final FitnessStore store;
  final Exercise exercise;
  final bool pick;
  final OverhandPulldownGrip initialGrip;

  @override
  State<ExerciseDetail> createState() => _ExerciseDetailState();
}

class _ExerciseDetailState extends State<ExerciseDetail> {
  bool showMotion = false, paused = false;
  late OverhandPulldownGrip selectedGrip = widget.initialGrip;
  late Exercise exercise = widget.exercise.builtIn
      ? builtInExercises
                .where((item) => item.id == widget.exercise.id)
                .firstOrNull ??
            widget.exercise
      : widget.exercise;

  bool get hasGripChoice => exercise.supportsGrip;
  String get mediaId => hasGripChoice ? selectedGrip.mediaId : exercise.id;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('动作详情'),
        actions: [
          if (hasGripChoice && !widget.pick)
            IconButton(
              tooltip: '配重历史',
              icon: const Icon(Icons.history),
              onPressed: () => openPage<void>(
                context,
                PulldownHistoryPage(
                  widget.store,
                  exercise,
                  initialGrip: selectedGrip,
                ),
              ),
            ),
          if (!exercise.builtIn)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: '编辑动作',
              onPressed: () async {
                final edited = await openPage<Exercise>(
                  context,
                  CustomExercisePage(widget.store, initial: exercise),
                );
                if (mounted && edited != null)
                  setState(() => exercise = edited);
              },
            ),
        ],
      ),
      bottomNavigationBar: widget.pick
          ? SafeArea(
              minimum: const EdgeInsets.fromLTRB(18, 8, 18, 9),
              child: FilledButton.icon(
                onPressed: () => Navigator.pop<ExerciseSelection>(context, (
                  exercise: exercise,
                  grip: hasGripChoice ? selectedGrip : null,
                )),
                icon: const Icon(Icons.add),
                label: const Text('添加这个动作'),
              ),
            )
          : null,
      body: PageBody(
        children: [
          Text(
            exercise.name,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 4),
          Text(
            [
              exercise.metadata,
              exercise.measure.label,
            ].where((part) => part.isNotEmpty).join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (exercise.builtIn) ...[
            const SizedBox(height: 18),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasGripChoice) ...[
                    GripPicker(
                      selected: selectedGrip,
                      onChanged: (grip) => setState(() {
                        selectedGrip = grip;
                        if (paused) {
                          showMotion = false;
                          paused = false;
                        }
                      }),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (showMotion && !reduceMotion)
                    TickerMode(
                      enabled: !paused,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(13),
                        child: AspectRatio(
                          key: ValueKey(mediaId),
                          aspectRatio: 1.38,
                          child: _motionImage(context),
                        ),
                      ),
                    )
                  else
                    _frames(context),
                  const SizedBox(height: AppSpace.sm),
                  Wrap(
                    spacing: AppSpace.md,
                    runSpacing: AppSpace.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!reduceMotion)
                        OutlinedButton.icon(
                          onPressed: () => setState(() {
                            if (!showMotion) {
                              showMotion = true;
                            } else {
                              paused = !paused;
                            }
                          }),
                          icon: Icon(
                            showMotion && !paused
                                ? Icons.pause
                                : Icons.play_arrow,
                          ),
                          label: Text(
                            showMotion ? (paused ? '继续播放' : '暂停动图') : '查看动图',
                          ),
                        ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: AppSpace.sm,
                        children: [
                          const ExcludeSemantics(
                            child: Icon(
                              Icons.circle,
                              color: AppColors.movementMuscle,
                              size: 9,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              exercise.isStretch ? '珊瑚色示意拉伸部位' : '珊瑚色示意发力部位',
                              style: context.type.bodySmall,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (hasGripChoice) ...[
            const SectionTitle('动作要点'),
            _instructions(
              context,
              selectedGrip.steps,
              selectedGrip.mistake,
              note: exercise.grips['肌群侧重点'],
            ),
          ] else if (exercise.grips.isNotEmpty) ...[
            const SectionTitle('握法与握距'),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (index, grip)
                      in exercise.grips.entries.indexed) ...[
                    if (index > 0) const Divider(height: 24),
                    Text(
                      grip.key,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(grip.value),
                  ],
                ],
              ),
            ),
          ],
          const SectionTitle('肌群图'),
          Surface(
            child: MuscleMap(
              primary: exercise.primary,
              secondary: exercise.secondary,
              primaryLabel: exercise.isStretch ? '主要拉伸' : '主要训练',
            ),
          ),
          if (!hasGripChoice &&
              (exercise.steps.isNotEmpty || exercise.mistake.isNotEmpty)) ...[
            const SectionTitle('动作要点'),
            _instructions(context, exercise.steps, exercise.mistake),
          ],
        ],
      ),
    );
  }

  Widget _instructions(
    BuildContext context,
    List<String> steps,
    String mistake, {
    String? note,
  }) => Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, step) in steps.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${index + 1}.  ',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: context.colors.primary,
                  ),
                ),
                Expanded(child: Text(step)),
              ],
            ),
          ),
        if (mistake.isNotEmpty) ...[
          const Divider(),
          Text('常见错误', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(mistake),
        ],
        if (note != null) ...[
          const Divider(),
          Text(note, style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    ),
  );

  Widget _motionImage(BuildContext context) {
    const host = String.fromEnvironment('EXERCISE_MOTION_BASE_URL');
    final angle = hasGripChoice ? ' · ${selectedGrip.label}' : '';
    final label = '${exercise.name}$angle循环动作示范';
    final local = Image.asset(
      movementAsset(mediaId),
      frameBuilder: movementPalette(mediaId),
      cacheWidth: 392,
      fit: BoxFit.contain,
      semanticLabel: label,
      errorBuilder: (_, _, _) => _frames(context),
    );
    final base = Uri.tryParse(host.endsWith('/') ? host : '$host/');
    if (base == null || base.scheme != 'https' || base.host.isEmpty)
      return local;
    final applyPalette = movementPalette(mediaId);
    return Image.network(
      base.resolve('$mediaId.webp').toString(),
      cacheWidth: 392,
      fit: BoxFit.contain,
      semanticLabel: label,
      errorBuilder: (_, _, _) => local,
      frameBuilder: (context, image, frame, synchronous) =>
          frame == null && !synchronous
          ? _frames(context)
          : applyPalette(context, image, frame, synchronous),
    );
  }

  Widget _frames(BuildContext context) => Row(
    spacing: 8,
    children: [
      for (var i = 0; i < 2; i++)
        Expanded(
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: 1.38,
                  child: Image.asset(
                    movementAsset(mediaId, i),
                    frameBuilder: movementPalette(mediaId, stillFrame: i),
                    cacheWidth: 392,
                    fit: BoxFit.cover,
                    semanticLabel: i == 0 ? '起始动作' : '动作位置',
                    errorBuilder: (_, _, _) => Center(
                      child: Icon(
                        Icons.accessibility_new,
                        color: context.colors.primary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                i == 0 ? '起始' : '动作位置',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
    ],
  );
}

class CustomExercisePage extends StatefulWidget {
  const CustomExercisePage(
    this.store, {
    super.key,
    this.seed = '',
    this.initial,
  });
  final FitnessStore store;
  final String seed;
  final Exercise? initial;

  @override
  State<CustomExercisePage> createState() => _CustomExercisePageState();
}

class _CustomExercisePageState extends State<CustomExercisePage> {
  final form = GlobalKey<FormState>();
  late String name = widget.initial?.name ?? widget.seed;
  late String equipment = widget.initial?.equipment ?? '';
  late String aliases = widget.initial?.aliases.join('、') ?? '';
  late String steps = widget.initial?.steps.join('\n') ?? '';
  late Measure measure = widget.initial?.measure ?? Measure.load;
  late Set<String> primary = {...?widget.initial?.primary};
  late Set<String> secondary = {...?widget.initial?.secondary};
  bool busy = false;

  Future<void> save() async {
    if (busy || !form.currentState!.validate()) return;
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      message(context, '请输入动作名称');
      return;
    }
    setState(() => busy = true);
    final exercise = Exercise(
      id: widget.initial?.id ?? widget.store.newId(),
      name: trimmedName,
      measure: measure,
      equipment: equipmentLabel(equipment.trim()),
      primary: primary.toList(),
      secondary: secondary.toList(),
      aliases: aliases
          .split(RegExp(r'[，,、]'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
      steps: steps
          .split('\n')
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(),
    );
    await safeAction(context, () async {
      await widget.store.saveExercise(exercise);
      if (mounted) Navigator.pop(context, exercise);
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.initial == null ? '新建自定义动作' : '编辑自定义动作')),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(18, 8, 18, 10),
      child: FilledButton(
        onPressed: busy ? null : save,
        child: const Text('保存动作'),
      ),
    ),
    body: Form(
      key: form,
      child: PageBody(
        children: [
          Surface(
            child: Column(
              children: [
                TextFormField(
                  key: const ValueKey('custom-name'),
                  initialValue: name,
                  decoration: const InputDecoration(labelText: '动作名称'),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty ? '请输入动作名称' : null,
                  onChanged: (value) => name = value,
                  maxLength: 50,
                ),
                DropdownButtonFormField<Measure>(
                  initialValue: measure,
                  decoration: const InputDecoration(labelText: '记录方式'),
                  items: [
                    for (final type in Measure.values)
                      DropdownMenuItem(value: type, child: Text(type.label)),
                  ],
                  onChanged: (value) =>
                      setState(() => measure = value ?? Measure.load),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: equipment,
                  decoration: const InputDecoration(labelText: '器械（可选）'),
                  onChanged: (value) => equipment = value,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: aliases,
                  decoration: const InputDecoration(labelText: '别名（用顿号分隔）'),
                  onChanged: (value) => aliases = value,
                ),
              ],
            ),
          ),
          const SectionTitle('肌群（可选）'),
          Surface(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('主要训练', style: Theme.of(context).textTheme.titleMedium),
                _chips(primary, secondary),
                const SizedBox(height: 8),
                Text('协同参与', style: Theme.of(context).textTheme.titleMedium),
                _chips(secondary, primary),
              ],
            ),
          ),
          const SectionTitle('动作要点（可选）'),
          TextFormField(
            initialValue: steps,
            minLines: 2,
            maxLines: 6,
            decoration: const InputDecoration(hintText: '每行一个动作要点'),
            onChanged: (value) => steps = value,
          ),
        ],
      ),
    ),
  );

  Widget _chips(Set<String> values, Set<String> other) => Wrap(
    spacing: 6,
    children: [
      for (final item in muscleNames.entries)
        FilterChip(
          label: Text(item.value),
          selected: values.contains(item.key),
          onSelected: (selected) => setState(() {
            if (selected) {
              values.add(item.key);
              other.remove(item.key);
            } else {
              values.remove(item.key);
            }
          }),
        ),
    ],
  );
}
