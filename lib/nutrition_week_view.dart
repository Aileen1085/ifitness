import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'design-system/tokens/nutrition_week_colors.dart';
import 'models.dart';
import 'nutrition.dart';
import 'nutrition_week_details.dart';
import 'nutrition_week_trend.dart';
import 'nutrition_widgets.dart';
import 'store.dart';
import 'ui.dart';

class NutritionWeekPage extends StatefulWidget {
  const NutritionWeekPage(
    this.store,
    this.day, {
    required this.onDay,
    super.key,
  });

  final FitnessStore store;
  final String day;
  final void Function(BuildContext, String) onDay;

  @override
  State<NutritionWeekPage> createState() => _NutritionWeekPageState();
}

class _NutritionWeekPageState extends State<NutritionWeekPage> {
  late DateTime _monday = startOfWeek(DateTime.parse(widget.day));
  late String _selectedDay = widget.day;
  Nutrient _nutrient = Nutrient.energy;
  bool _showDifference = false;

  void _openDay(String day) {
    setState(() => _selectedDay = day);
    widget.onDay(context, day);
  }

  Future<void> _openDetails() async {
    final palette = NutritionWeekColors.of(context);
    final day = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: palette.background,
      builder: (sheetContext) => FractionallySizedBox(
        heightFactor: .72,
        child: SafeArea(
          top: false,
          child: StatefulBuilder(
            builder: (context, update) => ListenableBuilder(
              listenable: widget.store,
              builder: (context, _) => PageBody(
                children: [
                  NutritionWeekDetails(
                    days: widget.store.nutritionWeek(_monday),
                    today: widget.store.today,
                    onDay: (day) => Navigator.of(sheetContext).pop(day),
                    showDifference: _showDifference,
                    onMode: (value) => update(() => _showDifference = value),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (mounted && day != null) _openDay(day);
  }

  @override
  Widget build(BuildContext context) {
    final palette = NutritionWeekColors.of(context);
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        centerTitle: true,
        title: const Text('饮食周报'),
        leadingWidth: AppSpace.target + AppSpace.lg,
        leading: Center(
          child: SizedBox.square(
            dimension: AppSpace.target,
            child: IconButton.filled(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              style: IconButton.styleFrom(
                backgroundColor: palette.paper,
                foregroundColor: context.colors.onSurface,
              ),
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.maybePop(context),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: widget.store,
          builder: (context, _) {
            final today = widget.store.today;
            final thisWeek = startOfWeek(DateTime.parse(today));
            final days = widget.store.nutritionWeek(_monday);
            final selected = days.any((day) => day.day == _selectedDay)
                ? _selectedDay
                : days
                      .lastWhere(
                        (day) => day.day.compareTo(today) <= 0,
                        orElse: () => days.first,
                      )
                      .day;
            final end = offsetDay(_monday, 6);
            final label = _monday.year == end.year
                ? '${dayLabel(_monday)} – ${dayLabel(end)}'
                : '${_monday.year}年${dayLabel(_monday)} – ${end.year}年${dayLabel(end)}';
            final series = {
              for (final nutrient in dailyNutrients)
                nutrient: WeekNutritionSeries(days, today, nutrient),
            };
            void select(Nutrient nutrient) =>
                setState(() => _nutrient = nutrient);

            return PageBody(
              key: ValueKey(dayKey(_monday)),
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpace.lg,
                AppSpace.xs,
                AppSpace.lg,
                AppSpace.lg,
              ),
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: '上一周',
                      onPressed: () =>
                          setState(() => _monday = offsetDay(_monday, -7)),
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Semantics(
                        value: _monday == thisWeek
                            ? '本周，${_monday.year}年'
                            : '${_monday.year}年',
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: context.type.titleMedium,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: '下一周',
                      onPressed: _monday.isBefore(thisWeek)
                          ? () =>
                                setState(() => _monday = offsetDay(_monday, 7))
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
                _WeekDates(
                  days: days,
                  today: today,
                  selected: selected,
                  onDay: _openDay,
                ),
                const SizedBox(height: AppSpace.lg),
                NutritionWeekTrend(
                  days: days,
                  today: today,
                  selectedDay: selected,
                  series: series[_nutrient]!,
                  onNutrient: select,
                  onDay: _openDay,
                ),
                const SizedBox(height: AppSpace.sm),
                Row(
                  spacing: AppSpace.xs,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text('日均摄入', style: context.type.titleLarge),
                      ),
                    ),
                    TextButton(
                      onPressed: _openDetails,
                      child: const Text('每日明细'),
                    ),
                  ],
                ),
                _MetricCards(
                  series: series.values.toList(),
                  selected: _nutrient,
                  onSelected: select,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _WeekDates extends StatelessWidget {
  const _WeekDates({
    required this.days,
    required this.today,
    required this.selected,
    required this.onDay,
  });

  final List<NutritionDay> days;
  final String today, selected;
  final ValueChanged<String> onDay;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final palette = NutritionWeekColors.of(context);
      const gap = AppSpace.xs / 2;
      final spacing = gap * (days.length - 1);
      final cell = math.max(
        AppSpace.target,
        (bounds.maxWidth - spacing) / days.length,
      );
      final dates = Row(
        mainAxisSize: MainAxisSize.min,
        spacing: gap,
        children: [
          for (final day in days)
            SizedBox(
              width: cell,
              child: _DatePill(
                key: ValueKey('week-strip-${day.day}'),
                date: DateTime.parse(day.day),
                selected: day.day == selected,
                palette: palette,
                onTap: day.day.compareTo(today) <= 0
                    ? () => onDay(day.day)
                    : null,
              ),
            ),
        ],
      );
      return cell * days.length + spacing > bounds.maxWidth + .01
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: dates,
            )
          : dates;
    },
  );
}

class _DatePill extends StatelessWidget {
  const _DatePill({
    super.key,
    required this.date,
    required this.selected,
    required this.palette,
    this.onTap,
  });

  final DateTime date;
  final bool selected;
  final NutritionWeekColors palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final base = selected
        ? palette.onSelection
        : context.colors.onSurfaceVariant;
    final quiet = onTap == null
        ? context.colors.onSurfaceVariant
        : context.colors.onSurface;
    return Semantics(
      label: '${weekdays[date.weekday - 1]} ${dayLabel(date)}',
      selected: selected,
      button: onTap != null,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? palette.selection : palette.paper,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
            child: Column(
              spacing: AppSpace.xs,
              children: [
                Text(
                  weekdays[date.weekday - 1].substring(1),
                  style: context.type.labelSmall?.copyWith(color: base),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    color: selected ? palette.paper : palette.header,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.xs,
                      vertical: AppSpace.xs,
                    ),
                    child: Text(
                      '${date.day}',
                      style: context.type.labelLarge?.copyWith(color: quiet),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetricCards extends StatelessWidget {
  const _MetricCards({
    required this.series,
    required this.selected,
    required this.onSelected,
  });

  final List<WeekNutritionSeries> series;
  final Nutrient selected;
  final ValueChanged<Nutrient> onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final two =
          bounds.maxWidth >= 2 * AppSpace.weekMetricCard + AppSpace.sm &&
          MediaQuery.textScalerOf(context).scale(AppType.body) <=
              AppType.pageTitle;
      final width = two ? (bounds.maxWidth - AppSpace.sm) / 2 : bounds.maxWidth;
      return Wrap(
        spacing: AppSpace.sm,
        runSpacing: AppSpace.sm,
        children: [
          for (final item in series)
            SizedBox(
              width: width,
              child: _MetricCard(
                series: item,
                selected: item.nutrient == selected,
                onTap: () => onSelected(item.nutrient),
              ),
            ),
        ],
      );
    },
  );
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.series,
    required this.selected,
    required this.onTap,
  });

  final WeekNutritionSeries series;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = NutritionWeekColors.of(context);
    final nutrient = series.nutrient;
    final accent = palette.accent(nutrient);
    final mean = series.mean;
    return Semantics(
      label:
          '${nutrient.label}，${mean == null ? '暂无摄入' : '日均 ${nutrient.format(mean)}'}',
      selected: selected,
      button: true,
      onTap: onTap,
      excludeSemantics: true,
      child: Surface(
        key: ValueKey('week-metric-${nutrient.name}'),
        onTap: onTap,
        color: Color.lerp(palette.paper, accent.tint, selected ? .68 : .3),
        padding: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.md),
          child: Column(
            spacing: AppSpace.xs,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                spacing: AppSpace.xs,
                children: [
                  Expanded(
                    child: Text(
                      nutrient.shortLabel,
                      style: context.type.titleMedium,
                    ),
                  ),
                  NutritionWeekGlyph(nutrient),
                ],
              ),
              Row(
                spacing: AppSpace.sm,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mean == null
                              ? '—'
                              : mean
                                    .toStringAsFixed(
                                      nutrient == Nutrient.energy ? 0 : 1,
                                    )
                                    .replaceFirst(RegExp(r'\.0$'), ''),
                          style: context.metricStyle?.copyWith(
                            fontSize: AppType.section,
                          ),
                        ),
                        Text(nutrient.unit, style: context.type.bodySmall),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: AppSpace.weekSpark,
                      child: CustomPaint(
                        painter: _MetricSparkline(
                          series.intakes,
                          accent.chart,
                          accent.tint,
                          line:
                              nutrient == Nutrient.energy ||
                              nutrient == Nutrient.protein,
                          rtl: Directionality.of(context) == TextDirection.rtl,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricSparkline extends CustomPainter {
  const _MetricSparkline(
    this.values,
    this.ink,
    this.tint, {
    required this.line,
    required this.rtl,
  });

  final List<double?> values;
  final Color ink, tint;
  final bool line, rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || values.isEmpty) return;
    final known = values.whereType<double>().toList();
    if (known.isEmpty) return;
    final max = known.reduce(math.max);
    final cell = size.width / values.length;
    double x(int index) =>
        cell * ((rtl ? values.length - 1 - index : index) + .5);
    if (line) {
      final min = known.reduce(math.min);
      final span = math.max(max - min, max * .20);
      final paint = Paint()
        ..color = ink
        ..strokeWidth = AppSpace.stroke
        ..strokeCap = StrokeCap.round;
      Offset? previous;
      for (final (index, value) in values.indexed) {
        if (value == null) {
          previous = null;
          continue;
        }
        final ratio = span == 0 ? .5 : (value - min) / span;
        final point = Offset(x(index), size.height * (.83 - .66 * ratio));
        if (previous != null) canvas.drawLine(previous, point, paint);
        canvas.drawCircle(point, AppSpace.stroke, paint);
        previous = point;
      }
      return;
    }
    final bar = math.min(AppSpace.sm, cell * .6);
    final latest = values.lastIndexWhere((value) => value != null);
    for (final (index, value) in values.indexed) {
      if (value == null) continue;
      final height = math.max(
        AppSpace.stroke,
        max == 0 ? 0.0 : value / max * (size.height - AppSpace.xs),
      );
      final center = x(index);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(center - bar / 2, size.height - height, bar, height),
          const Radius.circular(AppSpace.xs),
        ),
        Paint()..color = index == latest ? ink : Color.lerp(tint, ink, .44)!,
      );
    }
  }

  @override
  bool shouldRepaint(_MetricSparkline old) =>
      old.values != values ||
      old.ink != ink ||
      old.tint != tint ||
      old.line != line ||
      old.rtl != rtl;
}
