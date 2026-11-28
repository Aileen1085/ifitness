import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'store.dart';
import 'training_views.dart';
import 'ui.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage(this.store, {super.key});

  final FitnessStore store;

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime month = DateUtils.dateOnly(widget.store.now());
  String? selectedDay;

  void _showMonth(DateTime value) => setState(() {
    month = value;
    selectedDay = null;
  });

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) {
      final store = widget.store;
      final today = store.today;
      final start = DateTime(month.year, month.month);
      final lastDay = DateTime(month.year, month.month + 1, 0).day;
      final prefix = '${dayKey(start).substring(0, 7)}-';
      final currentMonth = today.startsWith(prefix);
      final sessionsByDay = <String, int>{};
      var sessions = 0;
      var groups = 0;
      for (final workout in store.saved) {
        if (!workout.day.startsWith(prefix)) continue;
        sessionsByDay.update(
          workout.day,
          (count) => count + 1,
          ifAbsent: () => 1,
        );
        sessions++;
        groups += workout.completedGroups;
      }
      final day = selectedDay ?? (currentMonth ? today : null);
      final textTheme = context.type;

      final narrow = MediaQuery.sizeOf(context).width < 392;
      final margin = narrow ? AppSpace.sm : AppSpace.page;

      return PageBody(
        padding: EdgeInsetsDirectional.fromSTEB(
          margin,
          AppSpace.md,
          margin,
          AppSpace.xl,
        ),
        children: [
          Surface(
            child: StatStrip([
              ('${sessionsByDay.length}', '训练天数'),
              ('$sessions', '训练场次'),
              ('$groups', '完成组数'),
            ], label: '本月概览'),
          ),
          const SizedBox(height: AppSpace.md),
          Surface(
            padding: EdgeInsets.symmetric(
              horizontal: narrow ? AppSpace.xs : AppSpace.sm,
              vertical: AppSpace.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: AppSpace.sm),
                  child: Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            '${start.year}年${start.month}月',
                            style: textTheme.headlineMedium,
                          ),
                        ),
                      ),
                      if (!currentMonth)
                        TextButton(
                          onPressed: () => _showMonth(DateTime.parse(today)),
                          child: const Text('本月'),
                        ),
                      IconButton(
                        tooltip: '上一月',
                        onPressed: () =>
                            _showMonth(DateTime(start.year, start.month - 1)),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      IconButton(
                        tooltip: '下一月',
                        onPressed: () =>
                            _showMonth(DateTime(start.year, start.month + 1)),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpace.md),
                Row(
                  children: [
                    for (final label in weekdays)
                      Expanded(
                        child: Center(
                          child: Text(
                            label.substring(1),
                            style: textTheme.bodySmall,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisExtent:
                        (MediaQuery.textScalerOf(context).scale(14) + 25)
                            .clamp(AppSpace.target, 80)
                            .toDouble(),
                    mainAxisSpacing: AppSpace.xs,
                  ),
                  children: [
                    for (var i = 1; i < start.weekday; i++)
                      const SizedBox.shrink(),
                    for (var i = 1; i <= lastDay; i++)
                      _dayTile(
                        context,
                        DateTime(start.year, start.month, i),
                        today: today,
                        selected: day,
                        sessionsByDay: sessionsByDay,
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      color: context.colors.primary,
                      size: 15,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text('已训练 · 点日期查看日报', style: textTheme.bodySmall),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (day != null && !sessionsByDay.containsKey(day)) ...[
            SectionTitle(dayLabel(DateTime.parse(day))),
            Surface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(day.compareTo(today) > 0 ? '可前往训练页安排计划。' : '当天没有训练记录。'),
                  if (day.compareTo(today) <= 0) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => launchWorkout(context, store, day: day),
                      icon: const Icon(Icons.add),
                      label: const Text('补记训练'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );

  Widget _dayTile(
    BuildContext context,
    DateTime date, {
    required String today,
    required String? selected,
    required Map<String, int> sessionsByDay,
  }) {
    final day = dayKey(date);
    final sessions = sessionsByDay[day];
    final colors = context.colors;
    final isSelected = day == selected;
    final dateColor = isSelected
        ? colors.onPrimary
        : sessions != null
        ? colors.onPrimaryContainer
        : day.compareTo(today) > 0
        ? colors.onSurfaceVariant
        : colors.onSurface;
    void openDay() {
      setState(() => selectedDay = day);
      if (sessions != null)
        openPage<void>(context, ReportPage(widget.store, day));
    }

    final radius = BorderRadius.circular(AppRadius.control);
    return Semantics(
      key: ValueKey('calendar-$day'),
      button: true,
      selected: isSelected,
      label:
          '${dayLabel(date)}${day == today ? '，今天' : ''}${sessions == null ? '' : '，$sessions 场训练，查看日报'}',
      onTap: openDay,
      excludeSemantics: true,
      child: InkWell(
        onTap: openDay,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
          child: Ink(
            decoration: BoxDecoration(
              color: isSelected
                  ? colors.primary
                  : sessions == null
                  ? null
                  : colors.primaryContainer,
              borderRadius: radius,
              border: day == today && !isSelected
                  ? Border.all(color: colors.primary)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '${date.day}',
                    style: context.type.bodySmall?.copyWith(
                      color: dateColor,
                      fontWeight: sessions == null
                          ? FontWeight.w500
                          : FontWeight.w800,
                    ),
                  ),
                ),
                if (sessions != null)
                  Icon(Icons.check_rounded, size: 11, color: dateColor),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
