import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'ui.dart';

// Indices in the bundled anatomy hit maps. Keep in sync with the artwork.
const _anatomyGroups = [
  'chest',
  'lats',
  'upperBack',
  'lowBack',
  'frontDelt',
  'sideDelt',
  'rearDelt',
  'biceps',
  'triceps',
  'forearm',
  'abs',
  'oblique',
  'glute',
  'gluteSide',
  'quads',
  'hamstrings',
  'calves',
];
const _anatomyWidth = 320;
const _anatomyHeight = 560;

class MuscleMap extends StatefulWidget {
  const MuscleMap({
    super.key,
    required this.primary,
    required this.secondary,
    this.compact = false,
    this.primaryLabel = '主要训练',
  });

  final Iterable<String> primary;
  final Iterable<String> secondary;
  final bool compact;
  final String primaryLabel;

  @override
  State<MuscleMap> createState() => _MuscleMapState();
}

class _MuscleMapState extends State<MuscleMap> {
  String? selected;

  @override
  Widget build(BuildContext context) {
    final main = widget.primary;
    final support = widget.secondary;
    final hasMuscles = main.isNotEmpty || support.isNotEmpty;
    if (!hasMuscles && !widget.compact) {
      return const Text('这个动作还没有标注肌群。');
    }
    final figures = Row(
      children: [
        for (final view in ['front', 'back'])
          Expanded(
            child: _AnatomyView(
              key: ValueKey(view),
              view: view,
              detailed: !widget.compact,
              primary: main,
              secondary: support,
              selected: selected,
              onSelect: _select,
            ),
          ),
      ],
    );
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!hasMuscles) const Text('计划中的动作尚未标注肌群。'),
        if (main.isNotEmpty) _labels(widget.primaryLabel, main, true),
        if (support.isNotEmpty) _labels('协同参与', support, false),
      ],
    );
    if (!widget.compact) {
      return Column(
        children: [
          figures,
          const SizedBox(height: AppSpace.lg),
          labels,
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, bounds) {
        final illustration = SizedBox(width: 148, child: figures);
        if (bounds.maxWidth < 290) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: illustration),
              const SizedBox(height: 12),
              labels,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: labels),
            const SizedBox(width: 12),
            illustration,
          ],
        );
      },
    );
  }

  void _select(String muscle) =>
      setState(() => selected = selected == muscle ? null : muscle);

  Widget _labels(String title, Iterable<String> values, bool primary) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    color: primary
                        ? AppColors.primaryMuscle
                        : AppColors.assistMuscle,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 7),
                Flexible(child: Text(title, style: context.type.titleMedium)),
              ],
            ),
            if (widget.compact) ...[
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    for (final (index, id) in values.indexed)
                      TextSpan(
                        text:
                            '${index == 0 ? '' : '、'}${muscleNames[id] ?? id}',
                        style: selected == id
                            ? const TextStyle(fontWeight: FontWeight.bold)
                            : null,
                      ),
                  ],
                ),
              ),
            ] else
              Wrap(
                spacing: 6,
                children: [
                  for (final id in values)
                    FilterChip(
                      label: Text(muscleNames[id] ?? id),
                      selected: selected == id,
                      onSelected: (_) => _select(id),
                    ),
                ],
              ),
          ],
        ),
      );
}

class _AnatomyView extends StatefulWidget {
  const _AnatomyView({
    super.key,
    required this.view,
    required this.detailed,
    required this.primary,
    required this.secondary,
    required this.selected,
    required this.onSelect,
  });

  final String view;
  final bool detailed;
  final Iterable<String> primary;
  final Iterable<String> secondary;
  final String? selected;
  final ValueChanged<String> onSelect;

  @override
  State<_AnatomyView> createState() => _AnatomyViewState();
}

class _AnatomyViewState extends State<_AnatomyView> {
  static final _hitMaps = <String, Future<ByteData?>>{};

  late final _index = _hitMaps.putIfAbsent(
    widget.view,
    () => _loadIndex(widget.view),
  );

  static Future<ByteData?> _loadIndex(String view) async {
    final data = await rootBundle.load('assets/anatomy/$view-index.png');
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    try {
      final image = (await codec.getNextFrame()).image;
      try {
        return await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.view == 'front' ? '正面' : '背面';
    final base = 'assets/anatomy/${widget.view}';
    final illustration = widget.detailed ? '$base-detail.webp' : '$base.webp';
    final highlights = {
      ...widget.secondary,
      ...widget.primary,
    }.where(_anatomyGroups.contains);
    return Column(
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: AspectRatio(
            aspectRatio: _anatomyWidth / _anatomyHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.control),
              child: ColoredBox(
                color: AppColors.artPaper,
                child: Semantics(
                  image: true,
                  label: '$title肌群示意',
                  child: LayoutBuilder(
                    builder: (context, constraints) => FutureBuilder<ByteData?>(
                      future: _index,
                      builder: (context, snapshot) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (event) {
                          final index = snapshot.data;
                          if (index == null) return;
                          final x =
                              (event.localPosition.dx /
                                      constraints.maxWidth *
                                      _anatomyWidth)
                                  .floor()
                                  .clamp(0, _anatomyWidth - 1);
                          final y =
                              (event.localPosition.dy /
                                      constraints.maxHeight *
                                      _anatomyHeight)
                                  .floor()
                                  .clamp(0, _anatomyHeight - 1);
                          final id = index.getUint8(
                            (y * _anatomyWidth + x) * 4,
                          );
                          if (id == 0 || id > _anatomyGroups.length) return;
                          final muscle = _anatomyGroups[id - 1];
                          if (highlights.contains(muscle))
                            widget.onSelect(muscle);
                        },
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              illustration,
                              fit: BoxFit.fill,
                              excludeFromSemantics: true,
                            ),
                            for (final muscle in highlights)
                              Image.asset(
                                '$base-$muscle.webp',
                                fit: BoxFit.fill,
                                excludeFromSemantics: true,
                                colorBlendMode: BlendMode.srcIn,
                                color: widget.primary.contains(muscle)
                                    ? AppColors.primaryMuscle.withValues(
                                        alpha: widget.selected == muscle
                                            ? (widget.detailed ? .73 : .91)
                                            : (widget.detailed ? .55 : .74),
                                      )
                                    : AppColors.assistMuscle.withValues(
                                        alpha: widget.selected == muscle
                                            ? (widget.detailed ? .67 : .86)
                                            : (widget.detailed ? .46 : .67),
                                      ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Text(title, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
