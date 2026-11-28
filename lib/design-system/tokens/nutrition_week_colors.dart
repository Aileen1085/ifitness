import 'package:material_ui/material_ui.dart';

import '../../nutrition.dart';
import 'app_tokens.dart';
import 'nutrition_colors.dart';

class NutritionWeekColors {
  const NutritionWeekColors({
    required this.background,
    required this.paper,
    required this.rule,
    required this.header,
    required this.today,
    required this.selection,
    required this.onSelection,
    required this.energy,
    required this.carbs,
    required this.protein,
    required this.fat,
  });

  final Color background, paper, rule, header, today, selection, onSelection;
  final NutritionAccent energy, carbs, protein, fat;

  static NutritionWeekColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;

  NutritionAccent accent(Nutrient nutrient) => switch (nutrient) {
    Nutrient.carbs => carbs,
    Nutrient.protein => protein,
    Nutrient.fat => fat,
    _ => energy,
  };

  static const _light = NutritionWeekColors(
    background: AppColors.lightBackground,
    paper: AppColors.lightSurface,
    rule: AppColors.lightBorder,
    header: AppColors.lightPanel,
    today: AppColors.lightSelected,
    selection: AppColors.seed,
    onSelection: AppColors.lightSurface,
    energy: NutritionColors.energyLight,
    carbs: NutritionColors.carbsLight,
    protein: NutritionColors.proteinLight,
    fat: NutritionColors.fatLight,
  );

  static const _dark = NutritionWeekColors(
    background: AppColors.darkBackground,
    paper: AppColors.darkSurface,
    rule: AppColors.darkBorder,
    header: AppColors.darkPanel,
    today: AppColors.darkSelected,
    selection: AppColors.darkPrimary,
    onSelection: AppColors.darkOnPrimary,
    energy: NutritionColors.energyDark,
    carbs: NutritionColors.carbsDark,
    protein: NutritionColors.proteinDark,
    fat: NutritionColors.fatDark,
  );
}
