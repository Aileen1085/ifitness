import 'package:material_ui/material_ui.dart';

import 'design-system/tokens/nutrition_week_colors.dart';
import 'models.dart';
import 'nutrition.dart';
import 'nutrition_widgets.dart';
import 'ui.dart';

class NutritionWeekDetails extends StatelessWidget {
  const NutritionWeekDetails({
    super.key,
    required this.days,
    required this.today,
    required this.onDay,
    required this.showDifference,
    required this.onMode,
  });

  final List<NutritionDay> days;
  final String today;
  final ValueChanged<String> onDay;
  final bool showDifference;
  final ValueChanged<bool> onMode;

  @override
  Widget build(BuildContext context) {
    final palette = NutritionWeekColors.of(context);
    final partial = days.any(
      (day) =>
          day.day.compareTo(today) <= 0 &&
          dailyNutrients.any(
            (item) =>
                day.intake.amount(item) != null && day.intake.missing(item) > 0,
          ),
    );
    return Column(
      spacing: AppSpace.sm,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
          child: Row(
            spacing: AppSpace.sm,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text('每日明细', style: context.type.titleMedium),
                    ),
                    Semantics(
                      label: '热量用千卡，其他营养素用克',
                      excludeSemantics: true,
                      child: Text('千卡 / g', style: context.type.bodySmall),
                    ),
                  ],
                ),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('摄入', key: ValueKey('week-intake-mode')),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('差值', key: ValueKey('week-difference-mode')),
                  ),
                ],
                selected: {showDifference},
                showSelectedIcon: false,
                onSelectionChanged: (value) => onMode(value.single),
                style: SegmentedButton.styleFrom(
                  backgroundColor: palette.paper,
                  selectedBackgroundColor: palette.energy.tint,
                  foregroundColor: context.colors.onSurfaceVariant,
                  selectedForegroundColor: palette.energy.ink,
                  side: BorderSide(color: palette.rule),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
                  minimumSize: const Size(AppSpace.target, AppSpace.target),
                ),
              ),
            ],
          ),
        ),
        Surface(
          color: palette.paper,
          padding: EdgeInsets.zero,
          child: LayoutBuilder(
            builder: (context, bounds) {
              final compact =
                  bounds.maxWidth >= AppSpace.weekDate + 4 * AppSpace.target &&
                  MediaQuery.textScalerOf(context).scale(AppType.body) <=
                      AppType.section;
              return Column(
                children: [
                  if (compact) const _LedgerHeader(),
                  for (final (index, day) in days.indexed) ...[
                    if (compact || index > 0)
                      Divider(
                        height: AppSpace.hairline,
                        thickness: AppSpace.hairline,
                        color: palette.rule,
                      ),
                    _LedgerDay(
                      key: ValueKey('nutrition-week-${day.day}'),
                      day: day,
                      current: day.day == today,
                      compact: compact,
                      showDifference: showDifference,
                      onTap: day.day.compareTo(today) <= 0
                          ? () => onDay(day.day)
                          : null,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
        if (partial)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
            child: Text('* 部分数据', style: context.type.bodySmall),
          ),
      ],
    );
  }
}

class _LedgerHeader extends StatelessWidget {
  const _LedgerHeader();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: NutritionWeekColors.of(context).header,
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.sm,
        vertical: AppSpace.sm,
      ),
      child: Row(
        children: [
          SizedBox(
            width: AppSpace.weekDate,
            child: Text('日期', style: context.type.bodySmall),
          ),
          for (final item in dailyNutrients)
            Expanded(child: _LedgerNutrientHeader(item)),
        ],
      ),
    ),
  );
}

class _LedgerNutrientHeader extends StatelessWidget {
  const _LedgerNutrientHeader(this.nutrient);
  final Nutrient nutrient;

  @override
  Widget build(BuildContext context) {
    final accent = NutritionWeekColors.of(context).accent(nutrient);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpace.xs,
      runSpacing: AppSpace.xs,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(color: accent.tint, shape: BoxShape.circle),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.xs),
            child: NutrientIcon(nutrient, size: AppSpace.md, color: accent.ink),
          ),
        ),
        Text(
          nutrient.shortLabel,
          style: context.type.labelSmall?.copyWith(color: accent.ink),
        ),
      ],
    );
  }
}

class _LedgerDay extends StatelessWidget {
  const _LedgerDay({
    required this.day,
    required this.current,
    required this.compact,
    required this.showDifference,
    required this.onTap,
    super.key,
  });

  final NutritionDay day;
  final bool current, compact, showDifference;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = NutritionWeekColors.of(context);
    final date = DateTime.parse(day.day);
    final dateLabel = '${weekdays[date.weekday - 1]} ${dayLabel(date)}';
    final hasExercise = day.creditedExercise > 0;
    final information = [
      dateLabel,
      if (current) '今天',
      if (onTap == null)
        '未到日期'
      else ...[
        if (hasExercise) '含活动热量 ${number(day.creditedExercise)} 千卡',
        if (day.workouts.incompleteCount > 0) '训练热量不完整',
        for (final nutrient in dailyNutrients) _spokenValue(nutrient),
      ],
    ].join('，');
    final icon = day.workouts.incompleteCount > 0
        ? Icons.info_outline
        : hasExercise
        ? Icons.bolt_rounded
        : null;
    final dateCell = Wrap(
      spacing: AppSpace.xs,
      runSpacing: AppSpace.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          compact ? '${date.month}/${date.day}' : dateLabel,
          style: context.type.labelMedium?.copyWith(
            color: current ? palette.energy.ink : context.colors.onSurface,
            fontWeight: current ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        if (icon != null && onTap != null)
          Tooltip(
            message: day.workouts.incompleteCount > 0
                ? '训练热量不完整'
                : '目标含活动热量 ${number(day.creditedExercise)} 千卡',
            child: Icon(icon, size: AppSpace.md, color: palette.energy.ink),
          ),
      ],
    );

    return Semantics(
      label: information,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          color: current ? palette.today : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpace.target),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.sm,
                vertical: AppSpace.xs,
              ),
              child: compact
                  ? Row(
                      children: [
                        SizedBox(width: AppSpace.weekDate, child: dateCell),
                        for (final nutrient in dailyNutrients)
                          Expanded(
                            child: _LedgerValue(
                              day,
                              nutrient,
                              enabled: onTap != null,
                              showDifference: showDifference,
                            ),
                          ),
                      ],
                    )
                  : Padding(
                      padding: const EdgeInsets.all(AppSpace.sm),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpace.sm,
                        children: [
                          Row(
                            children: [
                              Expanded(child: dateCell),
                              if (onTap != null)
                                const Icon(Icons.chevron_right),
                            ],
                          ),
                          if (day.intake.count > 0 && onTap != null)
                            for (final pair in [
                              dailyNutrients.take(2),
                              dailyNutrients.skip(2),
                            ])
                              Row(
                                spacing: AppSpace.sm,
                                children: [
                                  for (final nutrient in pair)
                                    Expanded(
                                      child: Column(
                                        spacing: AppSpace.xs,
                                        children: [
                                          _LedgerNutrientHeader(nutrient),
                                          _LedgerValue(
                                            day,
                                            nutrient,
                                            enabled: true,
                                            showDifference: showDifference,
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              )
                          else
                            Text(
                              onTap == null ? '未到日期' : '暂无记录',
                              style: context.type.bodySmall,
                            ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  String _spokenValue(Nutrient nutrient) {
    final intake = day.intake.amount(nutrient);
    if (intake == null) return '${nutrient.label}未记录';
    final difference = day.difference(nutrient);
    final missing = day.intake.missing(nutrient);
    return [
      '${nutrient.label} ${nutrient.format(intake)}',
      difference == null ? '未设目标' : intakeDifferenceLabel(difference, nutrient),
      if (missing > 0) '$missing 条未填',
    ].join('，');
  }
}

class _LedgerValue extends StatelessWidget {
  const _LedgerValue(
    this.day,
    this.nutrient, {
    required this.enabled,
    required this.showDifference,
  });

  final NutritionDay day;
  final Nutrient nutrient;
  final bool enabled, showDifference;

  @override
  Widget build(BuildContext context) {
    final value = enabled ? day.intake.amount(nutrient) : null;
    final delta = enabled ? day.difference(nutrient) : null;
    final target = enabled ? day.target(nutrient) : null;
    final partial = value != null && day.intake.missing(nutrient) > 0;
    final displayed = showDifference ? delta : value;
    final sign = showDifference && delta != null && delta.abs() >= .005
        ? delta > 0
              ? '+'
              : '−'
        : '';
    final accent = NutritionWeekColors.of(context).accent(nutrient);
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpace.xs,
      children: [
        Text(
          displayed == null
              ? '—'
              : '$sign${number(showDifference ? displayed.abs() : displayed)}${partial ? '*' : ''}',
          textAlign: TextAlign.center,
          style:
              (displayed == null
                      ? context.type.bodySmall
                      : context.type.labelLarge)
                  ?.copyWith(
                    color: showDifference && delta != null && delta > .005
                        ? accent.ink
                        : displayed == null
                        ? context.colors.onSurfaceVariant
                        : context.colors.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
        ),
        if (!showDifference &&
            value != null &&
            value.isFinite &&
            target != null &&
            target.isFinite &&
            target > 0)
          SizedBox(
            width: AppSpace.weekMeterWidth,
            child: LinearProgressIndicator(
              value: (value / target).clamp(0, 1),
              minHeight: AppSpace.weekMeterHeight,
              color: accent.chart,
              backgroundColor: accent.tint,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
      ],
    );
  }
}
