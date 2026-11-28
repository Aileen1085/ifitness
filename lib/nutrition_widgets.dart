import 'package:material_ui/material_ui.dart';

import 'design-system/tokens/nutrition_colors.dart';
import 'nutrition.dart';
import 'ui.dart';

extension NutrientStyle on Nutrient {
  String get shortLabel => this == Nutrient.carbs ? '碳水' : label;

  NutritionAccent accent(BuildContext context) => switch (this) {
    Nutrient.energy =>
      context.darkMode
          ? NutritionColors.energyDark
          : NutritionColors.energyLight,
    Nutrient.carbs =>
      context.darkMode ? NutritionColors.carbsDark : NutritionColors.carbsLight,
    Nutrient.protein =>
      context.darkMode
          ? NutritionColors.proteinDark
          : NutritionColors.proteinLight,
    Nutrient.fat =>
      context.darkMode ? NutritionColors.fatDark : NutritionColors.fatLight,
    _ => (
      tint: context.colors.primaryContainer,
      ink: context.colors.primary,
      chart: context.colors.primary,
    ),
  };
}

class NutrientIcon extends StatelessWidget {
  const NutrientIcon(
    this.nutrient, {
    super.key,
    required this.color,
    this.size = AppSpace.lg,
  });

  final Nutrient nutrient;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => switch (nutrient) {
    Nutrient.carbs || Nutrient.protein || Nutrient.fat => Center(
      widthFactor: 1,
      heightFactor: 1,
      child: CustomPaint(
        size: Size.square(size),
        painter: _FoodIconPainter(nutrient, color),
      ),
    ),
    Nutrient.energy => Icon(
      Icons.local_fire_department_outlined,
      size: size,
      color: color,
    ),
    _ => Icon(Icons.circle_outlined, size: size, color: color),
  };
}

class _FoodIconPainter extends CustomPainter {
  const _FoodIconPainter(this.nutrient, this.color);

  final Nutrient nutrient;
  final Color color;
  static const _grid = 24.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _grid, size.height / _grid);
    final outline = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (nutrient) {
      case Nutrient.carbs:
        final bowl = Path()
          ..moveTo(2.5, 12)
          ..lineTo(21.5, 12)
          ..cubicTo(20.6, 17.2, 16.9, 20.3, 12, 20.3)
          ..cubicTo(7.1, 20.3, 3.4, 17.2, 2.5, 12)
          ..close()
          ..moveTo(4.5, 12)
          ..cubicTo(4.6, 9.8, 6.1, 8.2, 8.3, 8.1)
          ..cubicTo(9, 5.1, 14.5, 4.8, 15.7, 8.1)
          ..cubicTo(17.9, 8.2, 19.4, 9.8, 19.5, 12);
        canvas.drawPath(bowl, outline);
        canvas.drawLine(const Offset(9.5, 22), const Offset(14.5, 22), outline);
      case Nutrient.protein:
        final fish = Path()
          ..moveTo(2.5, 12)
          ..cubicTo(5.5, 6.4, 12, 5.4, 16.4, 10.2)
          ..lineTo(21.5, 7.5)
          ..lineTo(21.5, 16.5)
          ..lineTo(16.4, 13.8)
          ..cubicTo(12, 18.6, 5.5, 17.6, 2.5, 12)
          ..close();
        canvas.drawPath(fish, outline);
        canvas.drawCircle(const Offset(7.4, 11.5), 1, Paint()..color = color);
      case Nutrient.fat:
        final avocado = Path()
          ..moveTo(12, 2.8)
          ..cubicTo(8.9, 2.8, 8.3, 6.3, 6.4, 9.1)
          ..cubicTo(4.9, 11.3, 4.2, 13, 4.2, 15)
          ..cubicTo(4.2, 19.1, 7.5, 21.3, 12, 21.3)
          ..cubicTo(16.5, 21.3, 19.8, 19.1, 19.8, 15)
          ..cubicTo(19.8, 13, 19.1, 11.3, 17.6, 9.1)
          ..cubicTo(15.7, 6.3, 15.1, 2.8, 12, 2.8)
          ..close();
        canvas.drawPath(avocado, outline);
        canvas.drawCircle(const Offset(12, 14.8), 3, outline);
      default:
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FoodIconPainter oldDelegate) =>
      oldDelegate.nutrient != nutrient || oldDelegate.color != color;
}

class NutritionEnergyCard extends StatelessWidget {
  const NutritionEnergyCard({
    super.key,
    required this.title,
    required this.value,
    this.annotation,
    this.footer,
  });

  final String title, value;
  final String? annotation;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final accent = Nutrient.energy.accent(context);
    final colors = context.colors;
    final ink = colors.onSurface;
    return Surface(
      color: Color.lerp(colors.surface, accent.tint, .42),
      padding: const EdgeInsets.all(AppSpace.page),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.sm,
        children: [
          Row(
            spacing: AppSpace.sm,
            children: [
              NutrientIcon(Nutrient.energy, color: accent.ink),
              Expanded(
                child: Text(
                  title,
                  style: context.type.titleMedium?.copyWith(color: ink),
                ),
              ),
            ],
          ),
          Wrap(
            spacing: AppSpace.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                value,
                style: context.metricStyle?.copyWith(
                  color: ink,
                  fontSize: AppType.heroMetric,
                ),
              ),
              Text('千卡', style: context.type.bodyMedium?.copyWith(color: ink)),
            ],
          ),
          if (annotation != null)
            Text(annotation!, style: context.type.bodySmall),
          if (footer != null) footer!,
        ],
      ),
    );
  }
}

class NutritionMacroCards extends StatelessWidget {
  const NutritionMacroCards({
    super.key,
    required this.amount,
    this.target,
    this.detail,
  });

  final double? Function(Nutrient) amount;
  final double? Function(Nutrient)? target;
  final String? Function(Nutrient)? detail;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final tileWidth =
          (bounds.maxWidth - AppSpace.sm * (macroNutrients.length - 1)) /
          macroNutrients.length;
      final atNormalSize =
          tileWidth >= AppSpace.nutritionTileMin &&
          MediaQuery.textScalerOf(context).scale(AppType.body) <=
              AppType.section;
      final tiles = [
        for (final nutrient in macroNutrients)
          _MacroCard(
            nutrient,
            amount(nutrient),
            target?.call(nutrient),
            detail?.call(nutrient),
          ),
      ];
      return atNormalSize
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpace.sm,
              children: [for (final tile in tiles) Expanded(child: tile)],
            )
          : Column(spacing: AppSpace.sm, children: tiles);
    },
  );
}

class _MacroCard extends StatelessWidget {
  const _MacroCard(this.nutrient, this.amount, this.target, this.detail);

  final Nutrient nutrient;
  final double? amount, target;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final (:tint, :ink, :chart) = nutrient.accent(context);
    final value = amount;
    final goal = target;
    return Surface(
      color: Color.lerp(context.colors.surface, tint, .34),
      padding: const EdgeInsets.all(AppSpace.md),
      child: Column(
        spacing: AppSpace.xs,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpace.xs,
            runSpacing: AppSpace.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(color: tint, shape: BoxShape.circle),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.xs),
                  child: NutrientIcon(nutrient, color: ink),
                ),
              ),
              Text(nutrient.shortLabel, style: context.type.titleMedium),
            ],
          ),
          Text(
            nutrient.format(value),
            style: context.type.titleLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (goal != null) ...[
            if (value != null && goal > 0)
              LinearProgressIndicator(
                color: chart,
                backgroundColor: tint,
                value: (value / goal).clamp(0.0, 1.0),
                semanticsLabel: '${nutrient.label}摄入进度',
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            Text('目标 ${nutrient.format(goal)}', style: context.type.bodySmall),
          ],
          if (detail != null) Text(detail!, style: context.type.bodySmall),
        ],
      ),
    );
  }
}

String intakeDifferenceLabel(double difference, Nutrient nutrient) {
  if (difference.abs() < .005) return '与目标相同';
  final amount = nutrient.format(difference.abs());
  return difference < 0 ? '比目标少 $amount' : '比目标多 $amount';
}
