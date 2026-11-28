import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'nutrition.dart';
import 'nutrition_widgets.dart';
import 'store.dart';
import 'ui.dart';

class NutritionGoalPage extends StatefulWidget {
  const NutritionGoalPage(this.store, {super.key});

  final FitnessStore store;

  @override
  State<NutritionGoalPage> createState() => _NutritionGoalPageState();
}

class _NutritionGoalPageState extends State<NutritionGoalPage> {
  final _form = GlobalKey<FormState>();
  late final _fields = {
    for (final nutrient in macroNutrients)
      nutrient: _controller(
        widget.store.nutritionSettings.goal?.amount(nutrient),
      ),
  };
  late final _energy = _controller(
    widget.store.nutritionSettings.goal?.energyTarget,
  );
  late NutritionProfile? _profile = widget.store.nutritionSettings.profile;
  late NutritionIntent? _intent = widget.store.nutritionSettings.intent;
  late bool _includeExercise =
      widget.store.nutritionSettings.goal == null ||
      widget.store.nutritionSettings.includeExercise;
  bool _busy = false;

  @override
  void dispose() {
    _energy.dispose();
    for (final field in _fields.values) {
      field.dispose();
    }
    super.dispose();
  }

  NutritionGoal? _readGoal() {
    final carbs = decimal(_fields[Nutrient.carbs]!.text);
    final protein = decimal(_fields[Nutrient.protein]!.text);
    final fat = decimal(_fields[Nutrient.fat]!.text);
    if (carbs == null ||
        protein == null ||
        fat == null ||
        carbs < 0 ||
        protein < 0 ||
        fat < 0)
      return null;
    final goal = NutritionGoal(
      carbs: carbs,
      protein: protein,
      fat: fat,
      energyTarget: decimal(_energy.text),
    );
    return goal.macroCalories.isFinite ? goal : null;
  }

  Future<void> _estimate() async {
    FocusScope.of(context).unfocus();
    final next = await openPage<_GoalDraft>(
      context,
      _NutritionEstimator(
        widget.store,
        _profile,
        _intent ?? NutritionIntent.maintenance,
        _includeExercise,
      ),
    );
    if (!mounted || next == null) return;
    setState(() {
      _profile = next.profile;
      _intent = next.intent;
      _energy.clear();
      for (final nutrient in macroNutrients) {
        _fields[nutrient]!.text = number(next.goal.amount(nutrient)!);
      }
    });
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final goal = _readGoal();
    if (goal == null || goal.macroCalories <= 0) {
      message(context, '请填写三项营养素，至少一项大于零。');
      return;
    }
    if (_energy.text.trim().isNotEmpty && (goal.energyTarget ?? 0) <= 0) {
      message(context, '请输入大于零的热量。');
      return;
    }
    await _persist(
      NutritionSettings(
        goal: goal,
        profile: _profile,
        intent: _intent,
        includeExercise: _includeExercise,
      ),
    );
  }

  Future<void> _persist(NutritionSettings next) async {
    setState(() => _busy = true);
    await safeAction(context, () async {
      await widget.store.saveNutrition(next);
      if (mounted) Navigator.pop(context);
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final macros = _readGoal()?.macroCalories;
    final macroEnergy = macros == null ? null : number(macros.round());
    final customEnergy = _energy.text.trim().isNotEmpty;
    final colors = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('每日营养目标')),
      bottomNavigationBar: _GoalActionBar(
        busy: _busy,
        label: '保存目标',
        onPressed: _save,
      ),
      body: Form(
        key: _form,
        child: PageBody(
          children: [
            Surface(
              color: colors.primaryContainer,
              onTap: _busy ? null : _estimate,
              child: Row(
                spacing: AppSpace.md,
                children: [
                  IconTile(
                    Icons.auto_awesome_rounded,
                    color: colors.onPrimaryContainer,
                    background: colors.surface,
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpace.xs,
                      children: [
                        Text(
                          '估算推荐摄入',
                          style: context.type.titleMedium?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          _intent == null
                              ? '选择减脂、维持体重或增肌'
                              : '当前方向 · ${_intent!.label}',
                          style: context.type.bodySmall?.copyWith(
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.onPrimaryContainer),
                ],
              ),
            ),
            const SectionTitle('每日摄入目标'),
            Surface(
              child: Column(
                spacing: AppSpace.lg,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    key: const ValueKey('goal-energy'),
                    controller: _energy,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: '热量目标',
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      hintText: macroEnergy ?? '随营养素换算',
                      suffixText: '千卡',
                      helperText: customEnergy && macroEnergy != null
                          ? '三项营养素合计约 $macroEnergy 千卡'
                          : '留空时按下方三项营养素换算。',
                      helperMaxLines: 3,
                      suffixIcon: customEnergy
                          ? IconButton(
                              tooltip: '恢复自动换算',
                              onPressed: () => setState(_energy.clear),
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                    ),
                    validator: (value) {
                      if ((value ?? '').trim().isEmpty) return null;
                      return (decimal(value!) ?? 0) <= 0 ? '请输入大于零的热量' : null;
                    },
                    onChanged: (_) => setState(() {}),
                  ),
                  for (final nutrient in macroNutrients)
                    TextFormField(
                      key: ValueKey('goal-${nutrient.name}'),
                      controller: _fields[nutrient],
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: nutrient.label,
                        suffixText: 'g',
                        prefixIcon: NutrientIcon(
                          nutrient,
                          color: nutrient.accent(context).ink,
                          size: AppSpace.xl,
                        ),
                      ),
                      validator: (value) {
                        final grams = decimal(value ?? '');
                        return grams == null || grams < 0
                            ? '请输入大于或等于零的克数'
                            : null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                ],
              ),
            ),
            const SectionTitle('训练与热量'),
            Surface(
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('按训练调整热量'),
                subtitle: Text(
                  _includeExercise
                      ? '把额外训练的活动热量加入当天目标。估算目标时，日常活动量请排除这些训练。'
                      : '适合基础目标已包含平常训练的情况。训练消耗仍可查看。',
                ),
                value: _includeExercise,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _includeExercise = value),
              ),
            ),
            const SizedBox(height: AppSpace.md),
            Text('目标设置从今天起生效。', style: context.type.bodySmall),
            if (widget.store.nutritionSettings.goal != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : () async {
                          if (await confirm(
                                context,
                                '清除每日营养目标？',
                                '饮食记录会继续显示摄入量。',
                                '清除',
                              ) &&
                              mounted) {
                            await _persist(
                              NutritionSettings(profile: _profile),
                            );
                          }
                        },
                  child: const Text('清除当前目标'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

typedef _GoalDraft = ({
  NutritionProfile profile,
  NutritionIntent intent,
  NutritionGoal goal,
});

TextEditingController _controller(num? value) =>
    TextEditingController(text: value == null ? '' : number(value));

class _NutritionEstimator extends StatefulWidget {
  const _NutritionEstimator(
    this.store,
    this.previous,
    this.intent,
    this.includeExercise,
  );

  final FitnessStore store;
  final NutritionProfile? previous;
  final NutritionIntent intent;
  final bool includeExercise;

  @override
  State<_NutritionEstimator> createState() => _NutritionEstimatorState();
}

class _NutritionEstimatorState extends State<_NutritionEstimator> {
  final _form = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late bool _known = widget.previous?.measuredResting != null;
  late ActivityLevel? _activity = widget.previous?.activity;
  late MetabolicSex? _sex = widget.previous?.sex;
  late NutritionIntent _intent = widget.intent;
  late final _height = _controller(widget.previous?.height);
  late final _weight = _controller(
    widget.previous?.weight ??
        widget.store.latestWeightOn(widget.store.today)?.kg,
  );
  late final _age = _controller(widget.previous?.age);
  late final _resting = _controller(widget.previous?.measuredResting);
  NutritionProfile? _calculated;

  @override
  void dispose() {
    _scroll.dispose();
    _height.dispose();
    _weight.dispose();
    _age.dispose();
    _resting.dispose();
    super.dispose();
  }

  void _invalidate() {
    if (_calculated != null) setState(() => _calculated = null);
  }

  void _calculate() {
    FocusScope.of(context).unfocus();
    final formValid = _form.currentState!.validate();
    final activity = _activity;
    final resting = decimal(_resting.text);
    final height = decimal(_height.text);
    final weight = decimal(_weight.text);
    final age = int.tryParse(_age.text.trim());
    if (!formValid ||
        activity == null ||
        (_known
            ? resting == null || resting <= 0
            : height == null ||
                  height <= 0 ||
                  weight == null ||
                  weight <= 0 ||
                  age == null ||
                  age < 19 ||
                  age > 78 ||
                  _sex == null)) {
      message(context, '请检查估算资料。');
      return;
    }
    final profile = _known
        ? NutritionProfile(activity: activity, measuredResting: resting)
        : NutritionProfile(
            activity: activity,
            height: height,
            weight: weight,
            age: age,
            sex: _sex,
          );
    setState(() => _calculated = profile);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final estimate = _calculated?.estimate(_intent);
    return Scaffold(
      appBar: AppBar(title: const Text('估算推荐摄入')),
      bottomNavigationBar: _GoalActionBar(
        label: estimate == null ? '计算参考摄入' : '填入每日目标',
        onPressed: estimate == null
            ? _calculate
            : () => Navigator.pop(context, (
                profile: _calculated!,
                intent: _intent,
                goal: estimate.goal,
              )),
      ),
      body: Form(
        key: _form,
        child: PageBody(
          controller: _scroll,
          children: [
            Semantics(
              header: true,
              child: Text('你的目标', style: context.type.titleLarge),
            ),
            const SizedBox(height: AppSpace.md),
            Wrap(
              spacing: AppSpace.sm,
              runSpacing: AppSpace.sm,
              children: [
                for (final (intent, icon) in [
                  (NutritionIntent.fatLoss, Icons.trending_down_rounded),
                  (NutritionIntent.maintenance, Icons.balance_rounded),
                  (NutritionIntent.muscleGain, Icons.fitness_center_rounded),
                ])
                  ChoiceChip(
                    avatar: Icon(
                      _intent == intent ? Icons.check_rounded : icon,
                      size: AppSpace.lg,
                    ),
                    showCheckmark: false,
                    label: Text(intent.label),
                    selected: _intent == intent,
                    onSelected: (_) => setState(() => _intent = intent),
                  ),
              ],
            ),
            if (estimate != null) ...[
              const SectionTitle('每日推荐摄入'),
              _Recommendation(estimate),
              const SizedBox(height: AppSpace.lg),
              Surface(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const IconTile(Icons.tune_rounded),
                  title: const Text('编辑估算资料'),
                  subtitle: Text(
                    '静息消耗约 ${number(estimate.resting.round())} 千卡/日',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    setState(() => _calculated = null);
                    if (_scroll.hasClients) _scroll.jumpTo(0);
                  },
                ),
              ),
            ],
            if (estimate == null && _calculated != null) ...[
              const SizedBox(height: AppSpace.md),
              Semantics(
                liveRegion: true,
                child: EmptyPanel(
                  Icons.info_outline,
                  '暂时无法生成${_intent.label}建议',
                  _intent == NutritionIntent.fatLoss
                      ? '当前资料不适合自动给出减脂摄入量。可以查看维持体重的参考值。'
                      : '请核对基础代谢或身体资料后重新计算。',
                ),
              ),
            ],
            if (estimate == null) ..._profileForm(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _profileForm(BuildContext context) => [
    const SectionTitle('估算资料'),
    if (widget.includeExercise) ...[
      Text('日常活动量请按没有这些额外训练的一天选择。', style: context.type.bodySmall),
      const SizedBox(height: AppSpace.sm),
    ],
    Wrap(
      spacing: AppSpace.sm,
      runSpacing: AppSpace.sm,
      children: [
        for (final (known, label) in [(false, '按身体资料'), (true, '已知基础代谢')])
          ChoiceChip(
            label: Text(label),
            selected: _known == known,
            onSelected: (_) {
              if (known == _known) return;
              setState(() {
                _known = known;
                _calculated = null;
              });
            },
          ),
      ],
    ),
    const SizedBox(height: AppSpace.md),
    Surface(
      child: Column(
        spacing: AppSpace.md,
        children: [
          if (_known)
            _numberField('基础代谢（千卡/日）', _resting)
          else ...[
            _numberField('身高（cm）', _height),
            _numberField('体重（kg）', _weight),
            _numberField('年龄（岁）', _age, age: true),
            DropdownButtonFormField<MetabolicSex>(
              initialValue: _sex,
              isExpanded: true,
              decoration: const InputDecoration(labelText: '所用公式'),
              items: [
                for (final sex in MetabolicSex.values)
                  DropdownMenuItem(value: sex, child: Text(sex.label)),
              ],
              validator: (value) => value == null ? '请选择计算公式' : null,
              onChanged: (value) {
                _sex = value;
                _invalidate();
              },
            ),
          ],
          DropdownButtonFormField<ActivityLevel>(
            initialValue: _activity,
            isExpanded: true,
            itemHeight: null,
            isDense: false,
            selectedItemBuilder: (context) => [
              for (final activity in ActivityLevel.values)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(activity.label),
                ),
            ],
            decoration: const InputDecoration(labelText: '日常活动量'),
            items: [
              for (final activity in ActivityLevel.values)
                DropdownMenuItem(
                  value: activity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
                    child: Text(activity.label),
                  ),
                ),
            ],
            validator: (value) => value == null ? '请选择日常活动量' : null,
            onChanged: (value) {
              _activity = value;
              _invalidate();
            },
          ),
        ],
      ),
    ),
    const SizedBox(height: AppSpace.md),
    Text('适用于一般成年人。孕期、哺乳期或有特殊饮食需求时，以专业建议为准。', style: context.type.bodySmall),
  ];

  Widget _numberField(
    String label,
    TextEditingController controller, {
    bool age = false,
  }) => TextFormField(
    controller: controller,
    keyboardType: TextInputType.numberWithOptions(decimal: !age),
    decoration: InputDecoration(labelText: label),
    onChanged: (_) => _invalidate(),
    validator: (text) {
      if (age) {
        final value = int.tryParse((text ?? '').trim());
        return value == null || value < 19 || value > 78
            ? '此公式适用于 19–78 岁'
            : null;
      }
      final value = decimal(text ?? '');
      return value == null || value <= 0 ? '请输入大于零的数值' : null;
    },
  );
}

class _Recommendation extends StatelessWidget {
  const _Recommendation(this.estimate);

  final NutritionEstimate estimate;

  @override
  Widget build(BuildContext context) {
    final kcal = estimate.goal.calories.round();
    final maintenance = estimate.maintenance.round();
    final change = kcal - maintenance;
    final summary = change == 0
        ? '与估算维持热量相同'
        : '估计维持热量 ${number(maintenance)} 千卡 · ${change < 0 ? '减少' : '增加'} ${number(change.abs())} 千卡';
    return Column(
      spacing: AppSpace.sm,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: NutritionEnergyCard(
            title: '推荐热量',
            value: number(kcal),
            annotation: summary,
          ),
        ),
        NutritionMacroCards(amount: estimate.goal.amount),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
          child: Text('填入目标后，可以修改热量和各项克数。', style: context.type.bodySmall),
        ),
      ],
    );
  }
}

class _GoalActionBar extends StatelessWidget {
  const _GoalActionBar({
    required this.label,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => SafeArea(
    minimum: const EdgeInsets.fromLTRB(
      AppSpace.page,
      AppSpace.sm,
      AppSpace.page,
      AppSpace.md,
    ),
    child: Align(
      alignment: Alignment.bottomCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpace.pageWidth),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: busy ? null : onPressed,
            child: busy
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: AppSpace.sm,
                    children: [
                      SizedBox.square(
                        dimension: AppSpace.lg,
                        child: CircularProgressIndicator(
                          strokeWidth: AppSpace.xs,
                        ),
                      ),
                      const Text('保存中…'),
                    ],
                  )
                : Text(label),
          ),
        ),
      ),
    ),
  );
}
