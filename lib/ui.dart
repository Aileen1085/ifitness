import 'package:material_ui/material_ui.dart';

import 'companion_cat.dart';
import 'design-system/tokens/app_tokens.dart';

export 'design-system/tokens/app_tokens.dart';

extension DiaryTheme on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get type => Theme.of(this).textTheme;
  bool get darkMode => Theme.of(this).brightness == Brightness.dark;
  TextStyle? get metricStyle => type.headlineMedium?.copyWith(
    fontSize: AppType.metric,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

ThemeData fitnessTheme([Brightness brightness = Brightness.light]) {
  final dark = brightness == Brightness.dark;
  var colors = ColorScheme.fromSeed(
    seedColor: AppColors.seed,
    brightness: brightness,
  );
  if (!dark) {
    colors = colors.copyWith(
      primary: AppColors.seed,
      onPrimary: AppColors.lightSurface,
      surface: AppColors.lightSurface,
      onSurface: AppColors.lightInk,
      onSurfaceVariant: AppColors.lightMuted,
      surfaceDim: AppColors.lightSelected,
      surfaceBright: AppColors.lightSurface,
      surfaceContainerLowest: AppColors.lightSurface,
      surfaceContainerLow: AppColors.lightPanel,
      surfaceContainerHigh: AppColors.lightPanel,
      surfaceContainerHighest: AppColors.lightSelected,
      primaryContainer: AppColors.lightSelected,
      onPrimaryContainer: AppColors.lightInk,
      secondaryContainer: AppColors.lightSelected,
      onSecondaryContainer: AppColors.seed,
      surfaceContainer: AppColors.lightPanel,
      outline: AppColors.lightOutline,
      outlineVariant: AppColors.lightBorder,
    );
  } else {
    colors = colors.copyWith(
      primary: AppColors.darkPrimary,
      onPrimary: AppColors.darkOnPrimary,
      primaryContainer: AppColors.darkSelected,
      onPrimaryContainer: AppColors.darkInk,
      secondaryContainer: AppColors.darkSelected,
      onSecondaryContainer: AppColors.darkPrimary,
      surface: AppColors.darkSurface,
      onSurface: AppColors.darkInk,
      onSurfaceVariant: AppColors.darkMuted,
      surfaceDim: AppColors.darkBackground,
      surfaceBright: AppColors.darkSelected,
      surfaceContainerLowest: AppColors.darkBackground,
      surfaceContainerLow: AppColors.darkPanel,
      surfaceContainer: AppColors.darkPanel,
      surfaceContainerHigh: AppColors.darkPanel,
      surfaceContainerHighest: AppColors.darkSelected,
      outline: AppColors.darkOutline,
      outlineVariant: AppColors.darkBorder,
    );
  }
  final background = dark
      ? AppColors.darkBackground
      : AppColors.lightBackground;
  const buttonRadius = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
  final type = base.textTheme.copyWith(
    headlineLarge: base.textTheme.headlineLarge?.copyWith(
      fontSize: AppType.headline,
      height: 1.17,
      fontWeight: FontWeight.w700,
      color: colors.onSurface,
    ),
    headlineMedium: base.textTheme.headlineMedium?.copyWith(
      fontSize: AppType.pageTitle,
      height: 1.22,
      fontWeight: FontWeight.w700,
      color: colors.onSurface,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      fontSize: AppType.section,
      height: 1.3,
      fontWeight: FontWeight.w700,
      color: colors.onSurface,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      fontSize: AppType.cardTitle,
      height: 1.35,
      fontWeight: FontWeight.w700,
      color: colors.onSurface,
    ),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(
      fontSize: AppType.body,
      height: 1.5,
      color: colors.onSurface,
    ),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(
      fontSize: AppType.body,
      height: 1.5,
      color: colors.onSurface,
    ),
    bodySmall: base.textTheme.bodySmall?.copyWith(
      fontSize: AppType.caption,
      height: 1.45,
      color: colors.onSurfaceVariant,
    ),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      fontSize: AppType.control,
      height: 1.3,
      fontWeight: FontWeight.w600,
    ),
  );
  return base.copyWith(
    scaffoldBackgroundColor: background,
    textTheme: type,
    listTileTheme: ListTileThemeData(
      titleTextStyle: type.titleMedium,
      subtitleTextStyle: type.bodySmall,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      foregroundColor: colors.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: type.titleLarge,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.primary,
      surfaceTintColor: Colors.transparent,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? colors.onPrimary
              : colors.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => base.textTheme.labelMedium?.copyWith(
          fontSize: AppType.tab,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? colors.primary
              : colors.onSurfaceVariant,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: colors.surface,
      indicatorColor: colors.primaryContainer,
      selectedIconTheme: IconThemeData(color: colors.primary),
      selectedLabelTextStyle: base.textTheme.labelMedium?.copyWith(
        color: colors.primary,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.control),
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpace.md,
        vertical: AppSpace.md,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(0, AppSpace.target),
        shape: buttonRadius,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(0, AppSpace.target),
        side: BorderSide(color: colors.outline),
        shape: buttonRadius,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSpace.target, AppSpace.target),
        shape: buttonRadius,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size.square(AppSpace.target),
        tapTargetSize: MaterialTapTargetSize.padded,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: colors.surface,
      selectedColor: colors.primaryContainer,
      side: BorderSide(color: colors.outlineVariant),
      shape: buttonRadius,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

class Surface extends StatelessWidget {
  const Surface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.onTap,
    this.color,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppRadius.card);
    return Material(
      color: color ?? context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: context.darkMode
            ? BorderSide(color: context.colors.outlineVariant)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class TrainingFeature extends StatelessWidget {
  const TrainingFeature({
    super.key,
    required this.child,
    this.action,
    this.onCompanionTap,
  });

  final Widget child;
  final Widget? action;
  final VoidCallback? onCompanionTap;

  static Color ink(BuildContext context) =>
      context.darkMode ? context.colors.onSurface : AppColors.featureInk;
  static Color muted(BuildContext context) =>
      context.darkMode ? AppColors.featureMutedDark : AppColors.featureMuted;

  static ButtonStyle actionStyle(BuildContext context) =>
      FilledButton.styleFrom(
        backgroundColor: context.colors.primary,
        foregroundColor: context.colors.onPrimary,
      );

  static ButtonStyle secondaryStyle(BuildContext context) =>
      OutlinedButton.styleFrom(
        foregroundColor: ink(context),
        side: BorderSide(color: muted(context)),
      );

  @override
  Widget build(BuildContext context) {
    final dark = context.darkMode;
    final start = dark
        ? AppColors.darkFeatureStart
        : AppColors.lightFeatureStart;
    final end = dark ? AppColors.darkFeatureEnd : AppColors.lightFeatureEnd;
    return Material(
      color: start,
      borderRadius: BorderRadius.circular(AppRadius.feature),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [start, end],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final companionTap = onCompanionTap;
            final showArtwork =
                companionTap != null &&
                bounds.maxWidth >= 270 &&
                MediaQuery.textScalerOf(context).scale(AppType.body) <= 19;
            final artworkSize = (bounds.maxWidth * .42).clamp(
              0.0,
              AppSpace.bannerArtSize,
            );
            return Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _FeatureArcs(
                      ink(context).withValues(alpha: dark ? .07 : .045),
                      Directionality.of(context),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    AppSpace.page,
                    AppSpace.page,
                    showArtwork
                        ? artworkSize + AppSpace.lg
                        : action == null
                        ? AppSpace.page
                        : AppSpace.target + AppSpace.sm,
                    AppSpace.page,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: showArtwork
                          ? artworkSize + AppSpace.xl - 2 * AppSpace.page
                          : 0,
                    ),
                    child: companionTap != null && !showArtwork
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              child,
                              const SizedBox(height: AppSpace.sm),
                              IconButton(
                                tooltip: CompanionCatEntry.openLabel,
                                onPressed: companionTap,
                                icon: const Icon(Icons.pets_rounded),
                              ),
                            ],
                          )
                        : child,
                  ),
                ),
                if (showArtwork)
                  PositionedDirectional(
                    end: AppSpace.lg,
                    bottom: AppSpace.lg,
                    width: artworkSize,
                    height: artworkSize,
                    child: CompanionCatEntry(onTap: companionTap),
                  ),
                if (action != null)
                  PositionedDirectional(
                    top: AppSpace.sm,
                    end: AppSpace.sm,
                    child: action!,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FeatureArcs extends CustomPainter {
  const _FeatureArcs(this.color, this.direction);
  final Color color;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(direction == TextDirection.ltr ? size.width : 0, 0);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSpace.md;
    for (final radius in [56.0, 84.0, 112.0]) {
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(_FeatureArcs old) =>
      old.color != color || old.direction != direction;
}

class StatStrip extends StatelessWidget {
  const StatStrip(this.stats, {super.key, this.label});

  final List<(String, String)> stats;
  final String? label;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (label != null) ...[
        Text(label!, style: context.type.titleMedium),
        const SizedBox(height: AppSpace.md),
      ],
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, (value, caption)) in stats.indexed)
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.only(
                  start: index == 0 ? 0 : AppSpace.md,
                  end: AppSpace.xs,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(value, style: context.metricStyle),
                    const SizedBox(height: AppSpace.xs),
                    Text(caption, style: context.type.bodySmall),
                  ],
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.controller,
    this.padding = const EdgeInsetsDirectional.fromSTEB(
      AppSpace.page,
      AppSpace.md,
      AppSpace.page,
      AppSpace.xl,
    ),
  });
  final List<Widget> children;
  final ScrollController? controller;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpace.pageWidth),
      child: ListView(
        controller: controller,
        padding: padding,
        children: children,
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.section, bottom: AppSpace.md),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: context.type.titleLarge),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.color, this.background});
  final IconData icon;
  final Color? color, background;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: background ?? context.colors.primaryContainer,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, size: 21, color: color ?? context.colors.primary),
  );
}

class EmptyPanel extends StatelessWidget {
  const EmptyPanel(
    this.icon,
    this.title,
    this.description, {
    super.key,
    this.action,
  });
  final IconData icon;
  final String title, description;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Surface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconTile(icon),
        const SizedBox(height: 12),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(description, style: Theme.of(context).textTheme.bodySmall),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

void message(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

Future<void> safeAction(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (error, stack) {
    debugPrint('Operation failed: $error\n$stack');
    if (context.mounted) message(context, '操作未完成，请重试。');
  }
}

Future<bool> confirm(
  BuildContext context,
  String title,
  String note,
  String label,
) async {
  if (!isCurrentRoute(context)) return false;
  return await showDialog<bool>(
        context: context,
        builder: (context) {
          void finish(bool confirmed) {
            if (isCurrentRoute(context)) Navigator.pop(context, confirmed);
          }

          return AlertDialog(
            title: Text(title),
            content: Text(note),
            actions: [
              TextButton(
                onPressed: () => finish(false),
                child: const Text('取消'),
              ),
              FilledButton(onPressed: () => finish(true), child: Text(label)),
            ],
          );
        },
      ) ??
      false;
}

bool isCurrentRoute(BuildContext context) =>
    context.mounted && ModalRoute.of(context)?.isCurrent == true;

Future<T?> openPage<T>(BuildContext context, Widget screen) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => screen));

String? positiveInt(String? value) =>
    (int.tryParse(value?.trim() ?? '') ?? 0) > 0 ? null : '请输入正整数';
