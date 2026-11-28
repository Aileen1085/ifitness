import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'store.dart';
import 'ui.dart';

class GripPicker extends StatelessWidget {
  const GripPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final OverhandPulldownGrip selected;
  final ValueChanged<OverhandPulldownGrip> onChanged;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: SegmentedButton<OverhandPulldownGrip>(
      showSelectedIcon: false,
      segments: [
        for (final grip in OverhandPulldownGrip.values)
          ButtonSegment(value: grip, label: Text(grip.label)),
      ],
      selected: {selected},
      onSelectionChanged: (selection) => onChanged(selection.single),
    ),
  );
}

class PulldownHistoryPage extends StatefulWidget {
  const PulldownHistoryPage(
    this.store,
    this.exercise, {
    super.key,
    required this.initialGrip,
  });

  final FitnessStore store;
  final Exercise exercise;
  final OverhandPulldownGrip initialGrip;

  @override
  State<PulldownHistoryPage> createState() => _PulldownHistoryPageState();
}

class _PulldownHistoryPageState extends State<PulldownHistoryPage> {
  late OverhandPulldownGrip? grip = widget.initialGrip;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('配重历史')),
    body: ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final records = widget.store
            .exerciseHistory(widget.exercise, grip: grip)
            .toList();
        final hasUnspecified = grip == null
            ? records.isNotEmpty
            : widget.store.exerciseHistory(widget.exercise).isNotEmpty;
        final theme = Theme.of(context).textTheme;
        return PageBody(
          children: [
            Text(widget.exercise.name, style: theme.headlineMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final option in OverhandPulldownGrip.values)
                  ChoiceChip(
                    label: Text(option.label),
                    selected: grip == option,
                    onSelected: (_) => setState(() => grip = option),
                  ),
                if (hasUnspecified || grip == null)
                  ChoiceChip(
                    label: const Text('未记录握距'),
                    selected: grip == null,
                    onSelected: (_) => setState(() => grip = null),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (records.isEmpty)
              EmptyPanel(
                Icons.history,
                '暂无${grip?.label ?? '未记录握距'}的配重',
                '完成并保存训练后，配重和次数会出现在这里。',
              ),
            for (final record in records)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Surface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(record.workout.day, style: theme.titleMedium),
                      Text(record.workout.name, style: theme.bodySmall),
                      const SizedBox(height: 6),
                      Text(
                        record.sets
                            .map((set) => set.display(widget.exercise.measure))
                            .join(' · '),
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
