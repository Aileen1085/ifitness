import 'package:material_ui/material_ui.dart';

typedef NutritionAccent = ({Color tint, Color ink, Color chart});

abstract final class NutritionColors {
  static const NutritionAccent energyLight = (
    tint: Color(0xFFE5EEF8),
    ink: Color(0xFF345C80),
    chart: Color(0xFF4D769E),
  );
  static const NutritionAccent carbsLight = (
    tint: Color(0xFFF9EAC1),
    ink: Color(0xFF725720),
    chart: Color(0xFF9D7831),
  );
  static const NutritionAccent proteinLight = (
    tint: Color(0xFFE5EBDD),
    ink: Color(0xFF496044),
    chart: Color(0xFF647950),
  );
  static const NutritionAccent fatLight = (
    tint: Color(0xFFFFF0F3),
    ink: Color(0xFF855769),
    chart: Color(0xFFA8647C),
  );

  static const NutritionAccent energyDark = (
    tint: Color(0xFF2D475F),
    ink: Color(0xFFDBE9F6),
    chart: Color(0xFFA1C9ED),
  );
  static const NutritionAccent carbsDark = (
    tint: Color(0xFF4C3B25),
    ink: Color(0xFFFBE7AD),
    chart: Color(0xFFEAC970),
  );
  static const NutritionAccent proteinDark = (
    tint: Color(0xFF364330),
    ink: Color(0xFFD0DFBF),
    chart: Color(0xFFB2C298),
  );
  static const NutritionAccent fatDark = (
    tint: Color(0xFF4B3440),
    ink: Color(0xFFFFE0EB),
    chart: Color(0xFFF4B7CC),
  );
}
