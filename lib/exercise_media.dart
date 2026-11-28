import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'movement_palette.dart';
import 'ui.dart';

String movementAsset(String id, [int? frame]) =>
    'assets/movements/$id${frame == null ? '' : '_$frame'}.webp';

class ExerciseThumbnail extends StatelessWidget {
  const ExerciseThumbnail(this.exercise, {super.key, this.grip});

  final Exercise exercise;
  final OverhandPulldownGrip? grip;

  static const width = 112.0;
  static const height = 80.0;
  static const _assetWidth = 392;

  @override
  Widget build(BuildContext context) {
    final placeholder = Center(
      child: Icon(
        Icons.fitness_center,
        size: 24,
        color: context.colors.onSurfaceVariant,
      ),
    );
    final mediaId = exercise.supportsGrip
        ? grip?.mediaId ?? exercise.id
        : exercise.id;
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: ColoredBox(
          color: exercise.builtIn
              ? AppColors.artPaper
              : context.colors.surfaceContainerLow,
          child: exercise.builtIn
              ? Image.asset(
                  movementAsset(mediaId, 0),
                  frameBuilder: movementPalette(mediaId, stillFrame: 0),
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                  cacheWidth: (width * MediaQuery.devicePixelRatioOf(context))
                      .round()
                      .clamp(width.toInt(), _assetWidth),
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => placeholder,
                )
              : placeholder,
        ),
      ),
    );
  }
}

class ExerciseCardContent extends StatelessWidget {
  const ExerciseCardContent(
    this.exercise, {
    super.key,
    this.grip,
    this.title,
    this.subtitle,
    this.trailing,
    this.details = const [],
  });

  final Exercise exercise;
  final OverhandPulldownGrip? grip;
  final String? title, subtitle;
  final Widget? trailing;
  final List<Widget> details;

  static const padding = EdgeInsetsDirectional.fromSTEB(
    AppSpace.sm,
    AppSpace.sm,
    AppSpace.md,
    AppSpace.sm,
  );

  @override
  Widget build(BuildContext context) => Row(
    spacing: AppSpace.md,
    children: [
      ExerciseThumbnail(exercise, grip: grip),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpace.xs,
          children: [
            Text(title ?? exercise.name, style: context.type.titleMedium),
            if (subtitle != null && subtitle!.isNotEmpty)
              Text(subtitle!, style: context.type.bodySmall),
            ...details,
          ],
        ),
      ),
      if (trailing != null) trailing!,
    ],
  );
}
