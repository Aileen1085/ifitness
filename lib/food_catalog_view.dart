import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'food_catalog.dart';
import 'models.dart';
import 'nutrition.dart';
import 'nutrition_widgets.dart';
import 'ui.dart';

class FoodCatalogPage extends StatefulWidget {
  const FoodCatalogPage({
    super.key,
    this.pick = false,
    this.initialQuery = '',
    this.onlineSearch = searchPackagedFoods,
  });

  final bool pick;
  final String initialQuery;
  final OnlineFoodSearch onlineSearch;

  @override
  State<FoodCatalogPage> createState() => _FoodCatalogPageState();
}

class _FoodCatalogPageState extends State<FoodCatalogPage> {
  late final _query = TextEditingController(text: widget.initialQuery);
  var _local = FoodItem.loadLocal();
  String? _category;
  List<FoodItem>? _online;
  String? _error;
  bool _searching = false;
  int _request = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _queryChanged(String _) => setState(() {
    _request++;
    _online = null;
    _error = null;
    _searching = false;
  });

  Future<void> _searchOnline() async {
    final query = _query.text.trim();
    if (query.isEmpty || _searching) return;
    FocusScope.of(context).unfocus();
    final request = ++_request;
    setState(() {
      _searching = true;
      _online = null;
      _error = null;
    });
    try {
      final found = await widget.onlineSearch(query);
      if (mounted && request == _request) {
        setState(() => _online = found);
      }
    } catch (error) {
      if (mounted && request == _request) {
        setState(
          () => _error = error is SocketException || error is TimeoutException
              ? '暂时连不上食品库，本地食品仍可使用。'
              : '联网食品库暂时无法返回结果，请稍后再试。',
        );
      }
    } finally {
      if (mounted && request == _request) setState(() => _searching = false);
    }
  }

  Future<void> _showFood(FoodItem item) async {
    final selection = await openPage<FoodItem>(
      context,
      _FoodFactsPage(item, pick: widget.pick),
    );
    if (mounted && selection != null) Navigator.pop(context, selection);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('食品库')),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSpace.pageWidth),
        child: FutureBuilder<List<FoodItem>>(
          future: _local,
          builder: (context, snapshot) {
            final local = snapshot.data ?? const <FoodItem>[];
            final categories = local
                .map((item) => item.category)
                .whereType<String>()
                .toSet();
            final filtered = local
                .where(
                  (item) =>
                      (_category == null || item.category == _category) &&
                      item.matches(_query.text),
                )
                .toList();
            return CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpace.page,
                    AppSpace.md,
                    AppSpace.page,
                    0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          key: const ValueKey('food-search'),
                          controller: _query,
                          onChanged: _queryChanged,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => FocusScope.of(context).unfocus(),
                          maxLength: 100,
                          decoration: InputDecoration(
                            labelText: '搜索食品或品牌',
                            prefixIcon: const Icon(Icons.search),
                            counterText: '',
                            suffixIcon: _query.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: '清空搜索',
                                    onPressed: () {
                                      _query.clear();
                                      _queryChanged('');
                                    },
                                    icon: const Icon(Icons.clear),
                                  ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.sm),
                        OutlinedButton.icon(
                          onPressed: _query.text.trim().isEmpty || _searching
                              ? null
                              : _searchOnline,
                          icon: const Icon(Icons.public_rounded),
                          label: const Text('联网搜包装食品'),
                        ),
                        if (_searching) ...[
                          const SizedBox(height: AppSpace.md),
                          const LinearProgressIndicator(
                            semanticsLabel: '正在联网搜索食品',
                          ),
                        ],
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpace.sm),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(
                                _error!,
                                style: context.type.bodySmall,
                              ),
                            ),
                          ),
                        if (_online case final List<FoodItem> found)
                          SectionTitle('联网结果 · ${found.length} 项'),
                      ],
                    ),
                  ),
                ),
                if (_online case final List<FoodItem> found)
                  if (found.isEmpty)
                    const SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: AppSpace.page),
                      sliver: SliverToBoxAdapter(
                        child: EmptyPanel(
                          Icons.search_off,
                          '没有找到包装食品',
                          '可以试试品牌加品名，或继续使用下方本地食品。',
                        ),
                      ),
                    )
                  else
                    _items(found),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.page,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionTitle(
                          '本地食品${local.isEmpty ? '' : ' · ${filtered.length} 项'}',
                        ),
                        if (categories.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: AppSpace.md),
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                spacing: AppSpace.sm,
                                children: [
                                  for (final category in [null, ...categories])
                                    ChoiceChip(
                                      label: Text(category ?? '全部'),
                                      selected: _category == category,
                                      onSelected: (_) =>
                                          setState(() => _category = category),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        if (snapshot.connectionState != ConnectionState.done)
                          const LinearProgressIndicator(
                            semanticsLabel: '正在载入本地食品',
                          )
                        else if (snapshot.hasError)
                          EmptyPanel(
                            Icons.error_outline,
                            '本地食品库暂时无法打开',
                            '可重试读取或联网搜索。',
                            action: TextButton(
                              onPressed: () =>
                                  setState(() => _local = FoodItem.loadLocal()),
                              child: const Text('重试'),
                            ),
                          )
                        else if (filtered.isEmpty)
                          const EmptyPanel(
                            Icons.search_off,
                            '没有匹配的本地食品',
                            '试试换个名称、切换分类，或联网搜索。',
                          ),
                      ],
                    ),
                  ),
                ),
                _items(filtered),
                const SliverToBoxAdapter(child: SizedBox(height: AppSpace.xl)),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _items(List<FoodItem> items) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
    sliver: SliverList.builder(
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final info = [
          if (item.brand != null) item.brand!,
          if (item.category != null) item.category!,
          if (item.nutrients[Nutrient.energy] case final double energy)
            Nutrient.energy.format(energy),
          if (item.unit case final unit?) '每 100 ${unit.label}',
        ];
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.sm),
          child: Surface(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.lg,
              vertical: AppSpace.xs,
            ),
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.name),
              subtitle: info.isEmpty ? null : Text(info.join(' · ')),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showFood(item),
            ),
          ),
        );
      },
    ),
  );
}

class _FoodFactsPage extends StatefulWidget {
  const _FoodFactsPage(this.item, {required this.pick});

  final FoodItem item;
  final bool pick;

  @override
  State<_FoodFactsPage> createState() => _FoodFactsPageState();
}

class _FoodFactsPageState extends State<_FoodFactsPage> {
  late Future<FoodItem>? _product = widget.item.nutrients.isEmpty
      ? readPackagedFood(widget.item)
      : null;

  @override
  Widget build(BuildContext context) => FutureBuilder<FoodItem>(
    future: _product,
    builder: (context, snapshot) {
      final item = snapshot.data ?? widget.item;
      final loading =
          _product != null && snapshot.connectionState != ConnectionState.done;
      return _scaffold(
        context,
        item,
        loading: loading,
        failed: snapshot.hasError,
      );
    },
  );

  Widget _scaffold(
    BuildContext context,
    FoodItem item, {
    required bool loading,
    required bool failed,
  }) => Scaffold(
    appBar: AppBar(title: const Text('营养成分')),
    bottomNavigationBar:
        widget.pick &&
            dailyNutrients.any(item.nutrients.containsKey) &&
            !loading
        ? SafeArea(
            minimum: const EdgeInsets.fromLTRB(
              AppSpace.page,
              AppSpace.sm,
              AppSpace.page,
              AppSpace.md,
            ),
            child: FilledButton(
              onPressed: () => Navigator.pop(context, item),
              child: const Text('使用这项食品'),
            ),
          )
        : null,
    body: PageBody(
      children: [
        Text(item.name, style: context.type.headlineMedium),
        if (item.brand != null)
          Text(item.brand!, style: context.type.bodySmall),
        const SizedBox(height: AppSpace.sm),
        Text(
          item.unit == null
              ? '每 100 g 或 100 mL，单位以包装为准'
              : '每 100 ${item.unit!.label}',
          style: context.type.bodySmall,
        ),
        const SizedBox(height: AppSpace.lg),
        if (loading)
          const LinearProgressIndicator(semanticsLabel: '正在读取包装营养表')
        else if (failed)
          EmptyPanel(
            Icons.cloud_off_outlined,
            '暂时无法读取包装营养表',
            '可以重试，或返回后手动填写包装上的数值。',
            action: TextButton(
              onPressed: () =>
                  setState(() => _product = readPackagedFood(widget.item)),
              child: const Text('重试'),
            ),
          )
        else if (item.nutrients.isEmpty)
          const EmptyPanel(Icons.info_outline, '暂无营养数据', '可以返回，按包装营养表手动填写。')
        else ...[
          if (item.nutrients[Nutrient.energy] case final double kcal)
            NutritionEnergyCard(title: '热量', value: number(kcal)),
          if (macroNutrients.any(item.nutrients.containsKey)) ...[
            const SizedBox(height: AppSpace.sm),
            NutritionMacroCards(amount: (nutrient) => item.nutrients[nutrient]),
          ],
          if (item.nutrients.keys.any(
            (nutrient) => !dailyNutrients.contains(nutrient),
          )) ...[
            const SectionTitle('其他营养成分'),
            Surface(
              child: Column(
                children: [
                  for (final nutrient in Nutrient.values)
                    if (!dailyNutrients.contains(nutrient))
                      if (item.nutrients[nutrient] case final double value)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpace.sm,
                          ),
                          child: Row(
                            spacing: AppSpace.lg,
                            children: [
                              Expanded(child: Text(nutrient.label)),
                              Expanded(
                                child: Text(
                                  nutrient.format(value),
                                  textAlign: TextAlign.end,
                                  style: context.type.titleMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                ],
              ),
            ),
          ],
        ],
        const SizedBox(height: AppSpace.md),
        Text(
          [item.source, if (item.sourceId != null) item.sourceId!].join(' · '),
          style: context.type.bodySmall,
        ),
        Text(
          item.unit == null ? '成分和份量请与包装标签核对。' : '为标准食物的参考值，烹调方式与品牌会影响实际营养。',
          style: context.type.bodySmall,
        ),
      ],
    ),
  );
}
