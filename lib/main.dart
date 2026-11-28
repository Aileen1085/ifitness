import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'calendar_view.dart';
import 'daily_views.dart';
import 'reminders.dart';
import 'repository.dart';
import 'store.dart';
import 'training_views.dart';
import 'ui.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      '动作示范与肌群图',
    ], await rootBundle.loadString('assets/asset_credits.md'));
  });
  runApp(const _Bootstrap());
}

class _Bootstrap extends StatefulWidget {
  const _Bootstrap();
  @override
  State<_Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<_Bootstrap> {
  late Future<FitnessStore> opening = _open();
  Future<FitnessStore> _open() async {
    final store = FitnessStore(
      await SqliteRepository.open(),
      SystemReminders(),
    );
    await store.open();
    return store;
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<FitnessStore>(
    future: opening,
    builder: (context, result) {
      if (result.hasData) return FitnessApp(result.data!);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: fitnessTheme(),
        darkTheme: fitnessTheme(Brightness.dark),
        home: Scaffold(
          body: Center(
            child: result.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('暂时无法打开本地记录'),
                      TextButton(
                        onPressed: () => setState(() => opening = _open()),
                        child: const Text('重试'),
                      ),
                    ],
                  )
                : const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: AppSpace.lg),
                      Text('正在打开本机记录'),
                    ],
                  ),
          ),
        ),
      );
    },
  );
}

class FitnessApp extends StatelessWidget {
  const FitnessApp(this.store, {super.key});
  final FitnessStore store;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: '健身日记',
    locale: const Locale('zh', 'CN'),
    supportedLocales: const [Locale('zh', 'CN'), Locale('en')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    debugShowCheckedModeBanner: false,
    theme: fitnessTheme(),
    darkTheme: fitnessTheme(Brightness.dark),
    home: _Home(store),
  );
}

class _Home extends StatefulWidget {
  const _Home(this.store);
  final FitnessStore store;
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> with WidgetsBindingObserver {
  static const tabs = [
    ('今天', Icons.home_outlined, Icons.home_rounded),
    ('训练', Icons.fitness_center_outlined, Icons.fitness_center),
    ('日历', Icons.calendar_month_outlined, Icons.calendar_month),
    ('设置', Icons.settings_outlined, Icons.settings),
  ];

  int index = 0;
  Timer? rollover;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    rollover?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    } else {
      rollover?.cancel();
    }
  }

  void _refresh() {
    unawaited(widget.store.reconcile());
    rollover?.cancel();
    final now = widget.store.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    rollover = Timer(
      tomorrow.difference(now) + const Duration(seconds: 1),
      _refresh,
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= AppSpace.railBreakpoint;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: index == tabs.length - 1 ? AppSpace.page : null,
        title: Row(
          children: [
            if (index == 0) ...[
              Image.asset(
                'assets/ui/app_mark.png',
                width: AppSpace.brandMark,
                height: AppSpace.brandMark,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: AppSpace.md),
            ],
            Text(['健身日记', '训练', '健身日历', '设置'][index]),
          ],
        ),
      ),
      body: SafeArea(
        bottom: wide,
        child: Row(
          children: [
            if (wide)
              NavigationRail(
                selectedIndex: index,
                labelType: NavigationRailLabelType.all,
                onDestinationSelected: (value) => setState(() => index = value),
                destinations: [
                  for (final (label, icon, selected) in tabs)
                    NavigationRailDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selected),
                      label: Text(label),
                    ),
                ],
              ),
            Expanded(
              key: const ValueKey('diary-pages'),
              child: IndexedStack(
                index: index,
                children: [
                  TodayPage(widget.store),
                  TrainingPage(widget.store),
                  CalendarPage(widget.store),
                  _Settings(widget.store),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: wide
          ? null
          : SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(
                AppSpace.page,
                AppSpace.xs,
                AppSpace.page,
                AppSpace.md,
              ),
              child: Align(
                heightFactor: 1,
                alignment: Alignment.bottomCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppSpace.navWidth,
                  ),
                  child: Material(
                    color: context.colors.surface,
                    elevation: 2,
                    shadowColor: context.colors.shadow.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    clipBehavior: Clip.antiAlias,
                    child: NavigationBar(
                      selectedIndex: index,
                      onDestinationSelected: (value) =>
                          setState(() => index = value),
                      destinations: [
                        for (final (label, icon, selected) in tabs)
                          NavigationDestination(
                            icon: Icon(icon),
                            selectedIcon: Icon(selected),
                            label: label,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _Settings extends StatelessWidget {
  const _Settings(this.store);
  final FitnessStore store;
  @override
  Widget build(BuildContext context) => PageBody(
    children: [
      Surface(
        onTap: () => openPage<void>(context, WaterSettingsPage(store)),
        child: Row(
          children: [
            const IconTile(Icons.notifications_none),
            const SizedBox(width: AppSpace.md),
            Expanded(child: Text('喝水目标与提醒', style: context.type.titleMedium)),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
      const SectionTitle('本机数据'),
      Surface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('训练、饮食、体重和饮水记录均保存在本机。', style: context.type.bodyMedium),
            const SizedBox(height: AppSpace.sm),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
              ),
              onPressed: () async {
                if (await confirm(
                      context,
                      '清除本机的个人记录？',
                      '计划、自定义动作、日志和提醒设置都会被清除。此操作无法撤销。',
                      '清除记录',
                    ) &&
                    context.mounted) {
                  await safeAction(context, store.clear);
                }
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text('清除个人记录'),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.section),
      Surface(
        onTap: () => showLicensePage(context: context, applicationName: '健身日记'),
        child: Row(
          children: [
            const IconTile(Icons.info_outline),
            const SizedBox(width: AppSpace.md),
            Expanded(child: Text('素材来源与开源许可', style: context.type.titleMedium)),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ],
  );
}
