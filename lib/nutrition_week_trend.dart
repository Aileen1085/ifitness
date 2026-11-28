import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design-system/tokens/nutrition_week_colors.dart';
import 'models.dart';
import 'nutrition.dart';
import 'nutrition_widgets.dart';
import 'ui.dart';

class WeekNutritionSeries {
  WeekNutritionSeries(List<NutritionDay> days, String today, this.nutrient)
    : intakes = [
        for (final day in days)
          day.day.compareTo(today) <= 0
              ? _valid(day.intake.amount(nutrient))
              : null,
      ],
      targets = [
        for (final day in days)
          day.day.compareTo(today) <= 0 ? _valid(day.target(nutrient)) : null,
      ];

  final Nutrient nutrient;
  final List<double?> intakes, targets;

  double? get mean {
    final known = intakes.whereType<double>().toList();
    if (known.isEmpty) return null;
    final mean = known.fold(0.0, (sum, value) => sum + value / known.length);
    return mean.isFinite ? mean : null;
  }

  static double? _valid(double? value) =>
      value != null && value.isFinite && value >= 0 ? value : null;
}

class NutritionWeekGlyph extends StatelessWidget {
  const NutritionWeekGlyph(this.nutrient, {super.key});
  final Nutrient nutrient;

  @override
  Widget build(BuildContext context) {
    final accent = NutritionWeekColors.of(context).accent(nutrient);
    return DecoratedBox(
      decoration: BoxDecoration(color: accent.tint, shape: BoxShape.circle),
      child: SizedBox.square(
        dimension: AppSpace.weekMetricIcon,
        child: NutrientIcon(nutrient, color: accent.ink),
      ),
    );
  }
}

class NutritionWeekTrend extends StatelessWidget {
  const NutritionWeekTrend({
    super.key,
    required this.days,
    required this.today,
    required this.selectedDay,
    required this.series,
    required this.onNutrient,
    required this.onDay,
  });

  final List<NutritionDay> days;
  final String today, selectedDay;
  final WeekNutritionSeries series;
  final ValueChanged<Nutrient> onNutrient;
  final ValueChanged<String> onDay;

  @override
  Widget build(BuildContext context) {
    final palette = NutritionWeekColors.of(context);
    final nutrient = series.nutrient;
    final accent = palette.accent(nutrient);
    final focus = days.indexWhere((day) => day.day == selectedDay);
    final focusIntake = focus < 0 ? null : series.intakes[focus];
    final known = [
      ...series.intakes,
      ...series.targets,
    ].whereType<double>().toList();
    final scale = known.isEmpty ? null : _WeekScale.forValues(known);
    return Surface(
      color: palette.paper,
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.sm,
              0,
              AppSpace.lg,
              0,
            ),
            child: Row(
              spacing: AppSpace.sm,
              children: [
                Expanded(
                  child: PopupMenuButton<Nutrient>(
                    tooltip: '切换营养指标',
                    onSelected: onNutrient,
                    initialValue: nutrient,
                    itemBuilder: (context) => [
                      for (final item in dailyNutrients)
                        PopupMenuItem(
                          value: item,
                          child: Row(
                            spacing: AppSpace.sm,
                            children: [
                              NutritionWeekGlyph(item),
                              Flexible(child: Text(item.shortLabel)),
                            ],
                          ),
                        ),
                    ],
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: AppSpace.target,
                      ),
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: AppSpace.sm,
                        ),
                        child: Row(
                          spacing: AppSpace.xs,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                '${nutrient.shortLabel}趋势',
                                style: context.type.titleLarge,
                              ),
                            ),
                            const Icon(
                              Icons.expand_more_rounded,
                              size: AppSpace.lg,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (focus >= 0)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          nutrient.format(focusIntake),
                          textAlign: TextAlign.end,
                          style: context.type.titleMedium,
                        ),
                        Text(
                          dayLabel(DateTime.parse(selectedDay)),
                          style: context.type.bodySmall,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpace.lg,
              AppSpace.xs,
              AppSpace.lg,
              AppSpace.sm,
            ),
            child: scale == null
                ? Text(
                    '这周暂无${nutrient.shortLabel}记录',
                    style: context.type.bodySmall,
                  )
                : Wrap(
                    spacing: AppSpace.md,
                    runSpacing: AppSpace.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _SeriesKey('摄入', Icons.show_chart_rounded, accent.ink),
                      _SeriesKey(
                        '目标',
                        Icons.more_horiz_rounded,
                        context.colors.onSurfaceVariant,
                      ),
                      Text(
                        '${_tick(scale.low)}–${_tick(scale.high)} ${nutrient.unit}',
                        style: context.type.bodySmall,
                      ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
            child: _WeekPlot(
              days: days,
              today: today,
              focus: focus,
              series: series,
              scale: scale,
              palette: palette,
              onDay: onDay,
            ),
          ),
        ],
      ),
    );
  }
}

class _SeriesKey extends StatelessWidget {
  const _SeriesKey(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: AppSpace.xs,
    children: [
      Icon(icon, color: color, size: AppSpace.lg),
      Text(label, style: context.type.bodySmall),
    ],
  );
}

class _WeekPlot extends StatelessWidget {
  const _WeekPlot({
    required this.days,
    required this.today,
    required this.focus,
    required this.series,
    required this.scale,
    required this.palette,
    required this.onDay,
  });

  final List<NutritionDay> days;
  final String today;
  final int focus;
  final WeekNutritionSeries series;
  final _WeekScale? scale;
  final NutritionWeekColors palette;
  final ValueChanged<String> onDay;

  @override
  Widget build(BuildContext context) {
    final axisSize = MediaQuery.textScalerOf(context).scale(AppType.tab);
    final plotScale = scale;
    final mean = series.mean;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label:
          '${series.nutrient.label}一周趋势，${mean == null ? '暂无摄入' : '日均 ${series.nutrient.format(mean)}'}',
      child: LayoutBuilder(
        builder: (context, bounds) {
          final minimum = AppSpace.target * days.length;
          final axisWidth = axisSize * 2 + AppSpace.sm;
          final axis =
              plotScale != null && bounds.maxWidth >= minimum + axisWidth;
          final area = math.max(
            minimum,
            bounds.maxWidth - (axis ? axisWidth : 0),
          );
          final chart = SizedBox(
            width: area,
            child: Stack(
              children: [
                if (plotScale != null)
                  PositionedDirectional(
                    top: 0,
                    start: 0,
                    end: 0,
                    height: AppSpace.weekPlot,
                    child: CustomPaint(
                      painter: _LinePlotPainter(
                        series: series,
                        scale: plotScale,
                        focus: focus,
                        ink: palette.accent(series.nutrient).chart,
                        target: context.colors.onSurfaceVariant,
                        grid: palette.rule,
                        paper: palette.paper,
                        rtl: Directionality.of(context) == TextDirection.rtl,
                      ),
                    ),
                  ),
                Row(
                  children: [
                    for (final (index, day) in days.indexed)
                      Expanded(
                        child: _ChartDate(
                          day: day,
                          intake: series.intakes[index],
                          target: series.targets[index],
                          nutrient: series.nutrient,
                          isSelected: focus == index,
                          showsPlot: plotScale != null,
                          onTap: day.day.compareTo(today) <= 0
                              ? () => onDay(day.day)
                              : null,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (axis)
                SizedBox(
                  width: axisWidth,
                  height: AppSpace.weekPlot,
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(end: AppSpace.xs),
                    child: ExcludeSemantics(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final value in [
                            plotScale.high,
                            plotScale.midpoint,
                            plotScale.low,
                          ])
                            Text(
                              _tick(value),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.type.labelSmall?.copyWith(
                                color: context.colors.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: area > bounds.maxWidth
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: chart,
                      )
                    : chart,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChartDate extends StatelessWidget {
  const _ChartDate({
    required this.day,
    required this.intake,
    required this.target,
    required this.nutrient,
    required this.isSelected,
    required this.showsPlot,
    required this.onTap,
  });

  final NutritionDay day;
  final double? intake, target;
  final Nutrient nutrient;
  final bool isSelected, showsPlot;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final date = DateTime.parse(day.day);
    final missing = day.intake.missing(nutrient);
    final label = [
      '${weekdays[date.weekday - 1]} ${dayLabel(date)}',
      if (onTap == null)
        '未到日期'
      else ...[
        intake == null
            ? '${nutrient.label}未记录'
            : '${nutrient.label}摄入 ${nutrient.format(intake)}',
        target == null ? '未设目标' : '目标 ${nutrient.format(target)}',
        if (intake != null && missing > 0) '$missing 条未填',
      ],
    ].join('，');
    return Semantics(
      label: label,
      button: onTap != null,
      selected: isSelected,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkWell(
          key: ValueKey('nutrition-trend-${day.day}'),
          onTap: onTap,
          child: Column(
            children: [
              if (showsPlot) const SizedBox(height: AppSpace.weekPlot),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSpace.target),
                child: Center(
                  child: Text(
                    '${date.day}',
                    style: context.type.labelSmall?.copyWith(
                      color: isSelected
                          ? NutritionWeekColors.of(context).energy.ink
                          : context.colors.onSurfaceVariant,
                      fontWeight: isSelected ? FontWeight.w700 : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekScale {
  const _WeekScale(this.low, this.high);

  factory _WeekScale.forValues(List<double> values) {
    final high = values.reduce(math.max);
    final low = values.reduce(math.min);
    if (high == 0) return const _WeekScale(0, 2);
    final range = math.max(high - low, high * .2);
    final step = range >= 500
        ? 100
        : range >= 50
        ? 10
        : range >= 10
        ? 5
        : 1;
    final bottom =
        (math.max(0, low - range * .22) / step).floorToDouble() * step;
    final top = ((high + range * .18) / step).ceilToDouble() * step;
    return top.isFinite && top > bottom
        ? _WeekScale(bottom, top)
        : _WeekScale(0, high);
  }

  final double low, high;
  double get midpoint => low + (high - low) / 2;
  double ratio(double value) => ((value - low) / (high - low)).clamp(0.0, 1.0);
}

String _tick(double value) =>
    value >= 10000 ? '${number(value / 1000)}k' : number(value);

class _LinePlotPainter extends CustomPainter {
  const _LinePlotPainter({
    required this.series,
    required this.scale,
    required this.focus,
    required this.ink,
    required this.target,
    required this.grid,
    required this.paper,
    required this.rtl,
  });

  final WeekNutritionSeries series;
  final _WeekScale scale;
  final int focus;
  final Color ink, target, grid, paper;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || series.intakes.isEmpty) return;
    const top = AppSpace.sm;
    final bottom = size.height - AppSpace.sm;
    final column = size.width / series.intakes.length;
    Offset point(int index, double value) => Offset(
      column * ((rtl ? series.intakes.length - 1 - index : index) + .5),
      bottom - (bottom - top) * scale.ratio(value),
    );
    final gridPaint = Paint()..color = grid;
    for (final value in [scale.low, scale.midpoint, scale.high]) {
      final y = point(0, value).dy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [ink.withValues(alpha: .16), ink.withValues(alpha: .015)],
    );
    final fill = Paint()
      ..shader = gradient.createShader(
        Rect.fromLTWH(0, top, size.width, bottom - top),
      );
    final line = Paint()
      ..color = ink
      ..strokeWidth = AppSpace.stroke
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    var points = <Offset>[];
    void drawSeries() {
      if (points.length < 2) return;
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        final before = points[i - 1];
        final next = points[i];
        final middle = (before.dx + next.dx) / 2;
        path.cubicTo(middle, before.dy, middle, next.dy, next.dx, next.dy);
      }
      canvas.drawPath(
        Path.from(path)
          ..lineTo(points.last.dx, bottom)
          ..lineTo(points.first.dx, bottom)
          ..close(),
        fill,
      );
      canvas.drawPath(path, line);
    }

    for (final (index, value) in series.intakes.indexed) {
      if (value == null) {
        drawSeries();
        points = [];
      } else {
        points.add(point(index, value));
      }
    }
    drawSeries();

    final dash = Paint()
      ..color = target
      ..strokeWidth = AppSpace.hairline
      ..strokeCap = StrokeCap.round;
    Offset? previous;
    for (final (index, value) in series.targets.indexed) {
      if (value == null) {
        previous = null;
        continue;
      }
      final next = point(index, value);
      if (previous != null) {
        final vector = next - previous;
        final length = vector.distance;
        for (var start = 0.0; start < length; start += AppSpace.sm) {
          final end = math.min(start + AppSpace.xs, length);
          canvas.drawLine(
            previous + vector * (start / length),
            previous + vector * (end / length),
            dash,
          );
        }
      }
      previous = next;
    }
    final dot = Paint();
    for (final (index, value) in series.intakes.indexed) {
      if (value == null) continue;
      final center = point(index, value);
      if (index == focus) {
        canvas.drawCircle(
          center,
          AppSpace.sm,
          dot..color = ink.withValues(alpha: .15),
        );
        canvas.drawCircle(
          center,
          AppSpace.xs + AppSpace.hairline,
          dot..color = paper,
        );
        canvas.drawCircle(center, AppSpace.xs, dot..color = ink);
      } else {
        canvas.drawCircle(center, AppSpace.stroke, dot..color = ink);
      }
    }
    for (final (index, value) in series.targets.indexed) {
      if (value != null &&
          (index == 0 || series.targets[index - 1] == null) &&
          (index == series.targets.length - 1 ||
              series.targets[index + 1] == null)) {
        canvas.drawCircle(
          point(index, value),
          AppSpace.stroke,
          dot..color = target,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LinePlotPainter old) =>
      old.series != series ||
      old.scale != scale ||
      old.focus != focus ||
      old.ink != ink ||
      old.target != target ||
      old.grid != grid ||
      old.paper != paper ||
      old.rtl != rtl;
}
