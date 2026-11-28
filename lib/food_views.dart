import 'package:material_ui/material_ui.dart';

import 'food_catalog.dart';
import 'food_catalog_view.dart';
import 'models.dart';
import 'nutrition.dart';
import 'nutrition_goal_view.dart';
import 'nutrition_week_view.dart';
import 'nutrition_widgets.dart';
import 'store.dart';
import 'training_views.dart';
import 'ui.dart';

class FoodPage extends StatelessWidget {
  const FoodPage(this.store, this.day, {this.fromReport = false, super.key});

  final FitnessStore store;
  final String day;
  final bool fromReport;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('饮食记录'),
      actions: [
        TextButton(
          onPressed: () => openPage<void>(
            context,
            NutritionWeekPage(
              store,
              day,
              onDay: (context, date) =>
                  openPage<void>(context, FoodPage(store, date)),
            ),
          ),
          child: const Text('周报'),
        ),
        const SizedBox(width: AppSpace.sm),
      ],
    ),
    body: ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final entries = store.food.where((entry) => entry.day == day).toList();
        final date = DateTime.parse(day);
        final previous = dayKey(DateTime(date.year, date.month, date.day - 1));
        final summary = store.nutritionDay(day);
        final settings = summary.settings;
        return PageBody(
          children: [
            Row(
              spacing: AppSpace.sm,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpace.xs,
                    children: [
                      Semantics(
                        header: true,
                        child: Text('每日营养', style: context.type.titleLarge),
                      ),
                      Text(dayLabel(date), style: context.type.bodySmall),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () =>
                      openPage<void>(context, NutritionGoalPage(store)),
                  child: Text(
                    day != store.today
                        ? '目标设置'
                        : settings.goal == null
                        ? '设定目标'
                        : '编辑目标',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.lg),
            _IntakeSummary(summary),
            if (summary.workouts.sessions.isNotEmpty ||
                summary.estimatedDeficit != null) ...[
              const SizedBox(height: AppSpace.md),
              _EnergyBalance(store, summary, fromReport: fromReport),
            ],
            const SizedBox(height: AppSpace.md),
            Surface(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const IconTile(Icons.menu_book_outlined),
                title: const Text('食品库'),
                subtitle: const Text('查营养成分 · 搜包装食品'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openPage<void>(context, const FoodCatalogPage()),
              ),
            ),
            for (var meal = 0; meal < meals.length; meal++) ...[
              SectionTitle(
                meals[meal],
                trailing: TextButton.icon(
                  key: ValueKey('add-food-$meal'),
                  onPressed: () =>
                      openPage<void>(context, FoodEditor(store, day, meal)),
                  icon: const Icon(Icons.add),
                  label: const Text('添加'),
                ),
              ),
              Surface(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!entries.any((entry) => entry.meal == meal))
                      const Text('还没有记录。'),
                    for (final entry in entries.where(
                      (entry) => entry.meal == meal,
                    ))
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(entry.name),
                        subtitle: Text(
                          [
                            '${number(entry.amount)} ${entry.unit.label}',
                            if (entry.calories != null)
                              Nutrient.energy.format(entry.calories),
                          ].join(' · '),
                        ),
                        onTap: () => openPage<void>(
                          context,
                          FoodEditor(store, day, entry.meal, entry: entry),
                        ),
                        trailing: IconButton(
                          tooltip: '删除食物',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => safeAction(
                            context,
                            () => store.deleteFood(entry.id),
                          ),
                        ),
                      ),
                    if (store.food.any(
                      (entry) => entry.day == previous && entry.meal == meal,
                    ))
                      TextButton.icon(
                        onPressed: () async {
                          if (await confirm(
                                context,
                                '复制上一天的${meals[meal]}？',
                                '食物会添加到当天，你可以调整份量。',
                                '复制',
                              ) &&
                              context.mounted) {
                            await safeAction(
                              context,
                              () => store.copyMeal(day, meal),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_outlined),
                        label: const Text('复制上一天这餐'),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

class _IntakeSummary extends StatelessWidget {
  const _IntakeSummary(this.day);
  final NutritionDay day;

  @override
  Widget build(BuildContext context) {
    final intake = day.intake;
    final energyAccent = Nutrient.energy.accent(context);
    final amount = intake.amount(Nutrient.energy);
    final goal = day.settings.goal;
    final target = day.target(Nutrient.energy);
    final missing = intake.missing(Nutrient.energy);
    final difference = day.difference(Nutrient.energy);
    final description = [
      if (target != null) '目标 ${Nutrient.energy.format(target)}',
      if (goal != null && day.settings.intent != null)
        day.settings.intent!.label,
      if (missing > 0) '$missing 条未填',
      if (intake.count == 0) '暂无饮食记录',
    ];
    return Column(
      spacing: AppSpace.sm,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NutritionEnergyCard(
          title: '已记录热量',
          value: amount == null ? '—' : number(amount),
          annotation: description.isEmpty ? null : description.join(' · '),
          footer: amount != null && target != null && target > 0
              ? Column(
                  spacing: AppSpace.xs,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LinearProgressIndicator(
                      value: (amount / target).clamp(0.0, 1.0),
                      semanticsLabel: '热量摄入进度',
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      color: energyAccent.chart,
                      backgroundColor: context.colors.surface,
                    ),
                    if (difference != null)
                      Text(
                        intakeDifferenceLabel(difference, Nutrient.energy),
                        style: context.type.bodySmall?.copyWith(
                          color: energyAccent.ink,
                        ),
                      ),
                  ],
                )
              : null,
        ),
        NutritionMacroCards(
          amount: intake.amount,
          target: day.target,
          detail: (nutrient) {
            final missing = intake.missing(nutrient);
            return missing > 0 ? '$missing 条未填' : null;
          },
        ),
      ],
    );
  }
}

class _EnergyBalance extends StatelessWidget {
  const _EnergyBalance(this.store, this.day, {required this.fromReport});

  final FitnessStore store;
  final NutritionDay day;
  final bool fromReport;

  @override
  Widget build(BuildContext context) {
    final energy = day.workouts.calories;
    final deficit = day.estimatedDeficit;
    final missing = day.workouts.incompleteCount;
    final hasWorkout = day.workouts.sessions.isNotEmpty;
    final lines = [
      if (energy != null)
        '活动热量 ${number(energy)} 千卡${day.creditedExercise > 0 ? ' · 已加到当天目标' : ''}',
      if (energy == null && hasWorkout) '运动消耗待补充',
      if (energy != null && day.settings.goal == null) '设定摄入目标后可随训练调整',
      if (energy != null &&
          day.settings.goal != null &&
          !day.settings.includeExercise)
        '按训练调整热量未开启',
      if (missing > 0) '$missing 场消耗不完整，点这里查看训练记录',
      if (deficit == null && day.settings.profile == null)
        '用身体资料或基础代谢估算目标后，可查看热量缺口',
      if (deficit == null &&
          day.settings.profile != null &&
          (day.intake.amount(Nutrient.energy) == null ||
              day.intake.missing(Nutrient.energy) > 0))
        '补齐摄入热量后可估算缺口',
      if (deficit != null)
        deficit.round() > 0
            ? '预计全日缺口 ${number(deficit.round())} 千卡'
            : deficit.round() < 0
            ? '预计全日盈余 ${number(-deficit.round())} 千卡'
            : '预计全日热量收支持平',
      if (deficit != null) '按已记摄入与全天估算消耗计算',
    ];
    return Surface(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const IconTile(Icons.monitor_heart_outlined),
        title: const Text('热量收支'),
        subtitle: Text(lines.join('\n')),
        trailing: hasWorkout ? const Icon(Icons.chevron_right) : null,
        onTap: hasWorkout
            ? () {
                if (fromReport) {
                  if (isCurrentRoute(context)) Navigator.pop(context);
                } else {
                  openTrainingReport(context, store, day.day);
                }
              }
            : null,
      ),
    );
  }
}

class FoodEditor extends StatefulWidget {
  const FoodEditor(this.store, this.day, this.meal, {super.key, this.entry});

  final FitnessStore store;
  final String day;
  final int meal;
  final FoodEntry? entry;

  @override
  State<FoodEditor> createState() => _FoodEditorState();
}

class _FoodEditorState extends State<FoodEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.entry?.name);
  late final _amount = TextEditingController(
    text: number(widget.entry?.amount ?? 100),
  );
  late final _fields = {
    for (final nutrient in dailyNutrients)
      nutrient: TextEditingController(text: _initial(nutrient)),
  };
  final _perUnit = <Nutrient, double>{};
  late FoodUnit? _unit = widget.entry?.unit ?? FoodUnit.grams;
  late String? _source = widget.entry?.source;
  bool _busy = false;

  bool get _lockedUnit => _source == localFoodSource;

  double? _intake(Nutrient nutrient) {
    final entry = widget.entry;
    return entry == null ? null : nutrient.intake(entry);
  }

  String _initial(Nutrient nutrient) {
    final value = _intake(nutrient);
    return value == null ? '' : number(value);
  }

  @override
  void initState() {
    super.initState();
    final existing = widget.entry;
    if (existing != null && existing.amount > 0) {
      for (final nutrient in dailyNutrients) {
        if (_intake(nutrient) case final double value) {
          _perUnit[nutrient] = value / existing.amount;
        }
      }
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  void _scaleNutrition() {
    final portion = decimal(_amount.text);
    if (portion == null || portion <= 0) return;
    for (final entry in _perUnit.entries) {
      final value = entry.value * portion;
      _fields[entry.key]!.text = value.isFinite ? number(value) : '';
    }
  }

  void _updateRate(Nutrient nutrient, String text) {
    final value = decimal(text);
    final portion = decimal(_amount.text);
    if (value == null || value < 0 || portion == null || portion <= 0) {
      _perUnit.remove(nutrient);
      return;
    }
    _perUnit[nutrient] = value / portion;
  }

  Future<void> _pick() async {
    FocusScope.of(context).unfocus();
    final item = await openPage<FoodItem>(
      context,
      FoodCatalogPage(pick: true, initialQuery: _name.text.trim()),
    );
    if (!mounted || item == null) return;
    setState(() {
      _name.text = item.name;
      _source = item.source;
      _unit = item.unit;
      _perUnit.clear();
      for (final nutrient in dailyNutrients) {
        _fields[nutrient]!.clear();
        if (item.nutrients[nutrient] case final double value) {
          _perUnit[nutrient] = value / 100;
        }
      }
      _scaleNutrition();
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    final invalid = _form.currentState!.validateGranularly();
    if (invalid.isNotEmpty) {
      await Scrollable.ensureVisible(invalid.first.context);
      return;
    }
    final unit = _unit;
    if (unit == null) {
      message(context, '请按包装选择克或毫升。');
      return;
    }
    setState(() => _busy = true);
    await safeAction(context, () async {
      double? value(Nutrient nutrient) => decimal(_fields[nutrient]!.text);
      await widget.store.saveFood(
        FoodEntry(
          widget.entry?.id ?? widget.store.newId(),
          widget.day,
          widget.meal,
          _name.text.trim(),
          decimal(_amount.text)!,
          value(Nutrient.energy),
          carbs: value(Nutrient.carbs),
          protein: value(Nutrient.protein),
          fat: value(Nutrient.fat),
          unit: unit,
          source: _source,
        ),
      );
      if (mounted) Navigator.pop(context);
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(meals[widget.meal])),
    bottomNavigationBar: SafeArea(
      minimum: const EdgeInsets.fromLTRB(
        AppSpace.page,
        AppSpace.sm,
        AppSpace.page,
        AppSpace.md,
      ),
      child: FilledButton(
        onPressed: _busy ? null : _save,
        child: const Text('保存食物'),
      ),
    ),
    body: Form(
      key: _form,
      child: PageBody(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                decoration: const InputDecoration(labelText: '食物名称'),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? '请输入食物名称' : null,
                onChanged: (_) {
                  if (_source != null) setState(() => _source = null);
                },
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _busy ? null : _pick,
                  icon: const Icon(Icons.search),
                  label: const Text('从食品库选择'),
                ),
              ),
              const SectionTitle('本次份量和营养'),
              Surface(
                child: Column(
                  spacing: AppSpace.md,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!_lockedUnit) ...[
                      if (_unit == null)
                        Text('按包装营养表选择份量单位。', style: context.type.bodySmall),
                      Wrap(
                        spacing: AppSpace.sm,
                        children: [
                          for (final unit in FoodUnit.values)
                            ChoiceChip(
                              label: Text(
                                unit == FoodUnit.grams ? '克（g）' : '毫升（mL）',
                              ),
                              selected: unit == _unit,
                              onSelected: (_) => setState(() => _unit = unit),
                            ),
                        ],
                      ),
                    ],
                    TextFormField(
                      key: const ValueKey('food-amount'),
                      controller: _amount,
                      decoration: InputDecoration(
                        labelText: '份量',
                        suffixText: _unit?.label,
                      ),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      validator: (value) =>
                          (decimal(value ?? '') ?? 0) <= 0 ? '请输入大于零的份量' : null,
                      onChanged: (_) => _scaleNutrition(),
                    ),
                    if (_unit case final unit?)
                      Wrap(
                        spacing: AppSpace.sm,
                        children: [
                          for (final amount in [50, 100, 150, 200])
                            ActionChip(
                              label: Text('$amount ${unit.label}'),
                              onPressed: () {
                                _amount.text = '$amount';
                                _scaleNutrition();
                              },
                            ),
                        ],
                      ),
                    Text(
                      _source == null
                          ? '营养值可留空。请填写这次实际吃的份量所含营养。'
                          : '营养值按本次份量换算，可手动调整。来源 $_source。',
                      style: context.type.bodySmall,
                    ),
                    for (final nutrient in dailyNutrients)
                      TextFormField(
                        key: ValueKey('food-${nutrient.name}'),
                        controller: _fields[nutrient],
                        decoration: InputDecoration(
                          labelText: nutrient.label,
                          suffixText: nutrient.unit,
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (value) => _updateRate(nutrient, value),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) return null;
                          final number = decimal(value!);
                          return number == null || number < 0
                              ? '请输入大于或等于零的数值'
                              : null;
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
