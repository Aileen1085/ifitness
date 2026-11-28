import 'package:material_ui/material_ui.dart';

import 'design-system/tokens/app_tokens.dart';

class CompanionCatEntry extends StatelessWidget {
  const CompanionCatEntry({super.key, required this.onTap});

  static const openLabel = '打开陪伴面板';

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: openLabel,
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.tile),
      child: const _CatArtwork(),
    ),
  );
}

Future<void> openCompanionCat(BuildContext context, String message) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _CompanionCatSheet(message),
    );

class _CatArtwork extends StatelessWidget {
  const _CatArtwork();

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/ui/training_cat.webp',
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );
}

class _CompanionCatSheet extends StatefulWidget {
  const _CompanionCatSheet(this.message);

  final String message;

  @override
  State<_CompanionCatSheet> createState() => _CompanionCatSheetState();
}

class _CompanionCatSheetState extends State<_CompanionCatSheet>
    with SingleTickerProviderStateMixin {
  late final _reaction = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );
  late final _scale = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 1, end: 1.06), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.06, end: 1), weight: 1),
  ]).animate(_reaction);
  bool _petted = false;

  @override
  void dispose() {
    _reaction.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = Theme.of(context).textTheme;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(0, 0, 0, AppSpace.lg),
      child: SizedBox(
        width: double.infinity,
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpace.md,
            children: [
              Semantics(
                header: true,
                child: Text('陪伴小猫', style: type.titleLarge),
              ),
              SizedBox.square(
                dimension: AppSpace.bannerArtSize + AppSpace.xl,
                child: ScaleTransition(
                  scale: _scale,
                  child: const _CatArtwork(),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  _petted ? '呼噜呼噜～' : widget.message,
                  style: type.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ),
              FilledButton.tonalIcon(
                onPressed: () {
                  if (!_petted) setState(() => _petted = true);
                  if (!MediaQuery.disableAnimationsOf(context)) {
                    _reaction.forward(from: 0);
                  }
                },
                icon: const Icon(Icons.pets_rounded),
                label: const Text('摸摸小猫'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
