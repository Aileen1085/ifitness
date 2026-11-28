import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';
import 'nutrition.dart';

const localFoodSource = 'USDA FoodData Central';
const packagedFoodSource = 'Open Food Facts';

class FoodItem {
  const FoodItem({
    required this.name,
    required this.nutrients,
    required this.source,
    this.sourceId,
    this.aliases = '',
    this.category,
    this.brand,
    this.unit,
  });

  factory FoodItem.fromLocal(Json data) {
    final declared = data['nutrients'] as Json;
    return FoodItem(
      name: data['name'] as String,
      aliases: data['aliases'] as String,
      category: data['category'] as String,
      unit: FoodUnit.grams,
      source: localFoodSource,
      sourceId: data['id'].toString(),
      nutrients: {
        for (final value in Nutrient.values)
          if (declared[value.name] case final num amount)
            value: amount.toDouble(),
      },
    );
  }

  final String name, source, aliases;
  final String? category, brand, sourceId;
  // The packaged label determines g vs mL when the online dataset is ambiguous.
  final FoodUnit? unit;
  final Map<Nutrient, double> nutrients;

  bool matches(String query) {
    final keywords = '$name $aliases'.toLowerCase();
    return query
        .toLowerCase()
        .trim()
        .split(RegExp(r'\s+'))
        .every(keywords.contains);
  }

  static Future<List<FoodItem>>? _localStore;

  static Future<List<FoodItem>> loadLocal() => _localStore ??= _loadLocal();

  static Future<List<FoodItem>> _loadLocal() async {
    try {
      final json =
          jsonDecode(await rootBundle.loadString('assets/foods/common.json'))
              as List;
      final foods = List<FoodItem>.unmodifiable(
        json.cast<Json>().map(FoodItem.fromLocal),
      );
      _localStore = SynchronousFuture(foods);
      return foods;
    } catch (_) {
      _localStore = null;
      rethrow;
    }
  }
}

typedef OnlineFoodSearch = Future<List<FoodItem>> Function(String query);

Future<List<FoodItem>> searchPackagedFoods(String query) async {
  final terms = query.trim().replaceAll(
    RegExp(r'[^\p{L}\p{N}\s.]', unicode: true),
    ' ',
  );
  if (terms.trim().isEmpty) return const [];
  final uri = Uri.https('search.openfoodfacts.org', '/search', {
    'q': terms,
    'langs': 'zh,en',
    'page_size': '18',
    'fields': 'code,product_name,brands,nutriments',
  });
  return decodePackagedFoods(await _foodRequest(uri));
}

Future<FoodItem> readPackagedFood(FoodItem item) async {
  final code = item.sourceId;
  if (code == null || !RegExp(r'^\d+$').hasMatch(code)) return item;
  final uri = Uri.https(
    'world.openfoodfacts.org',
    '/api/v2/product/$code.json',
    {'fields': 'code,product_name,product_name_zh,brands,nutriments'},
  );
  final response = jsonDecode(await _foodRequest(uri));
  final product = response is Map ? response['product'] : null;
  if (product is! Map) return item;
  return FoodItem(
    name: _productText(product['product_name_zh']) ?? item.name,
    brand: _productText(product['brands']) ?? item.brand,
    source: packagedFoodSource,
    sourceId: code,
    nutrients: _labelFacts(product['nutriments']),
  );
}

Future<String> _foodRequest(Uri uri) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 7);
  try {
    return await (() async {
      final request = await client.getUrl(uri);
      request.headers.set(
        HttpHeaders.userAgentHeader,
        'FitnessDiary/0.1.12 (com.exercise.exercise_diary)',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException(
          'Food request returned ${response.statusCode}',
          uri: uri,
        );
      }
      return utf8.decoder.bind(response).join();
    })().timeout(const Duration(seconds: 10));
  } finally {
    client.close(force: true);
  }
}

List<FoodItem> decodePackagedFoods(String source) {
  final decoded = jsonDecode(source);
  if (decoded is! Map || decoded['hits'] is! List) {
    throw const FormatException('Food search results are missing');
  }
  final results = <FoodItem>[];
  final seen = <String>{};
  for (final hit in decoded['hits'] as List) {
    if (hit is! Map) continue;
    final code = hit['code']?.toString();
    final name = _productText(hit['product_name']);
    if (name == null ||
        code == null ||
        !RegExp(r'^\d+$').hasMatch(code) ||
        !seen.add(code))
      continue;
    results.add(
      FoodItem(
        name: name,
        brand: _productText(hit['brands']),
        source: packagedFoodSource,
        sourceId: code,
        nutrients: _labelFacts(hit['nutriments']),
      ),
    );
  }
  return results;
}

Map<Nutrient, double> _labelFacts(Object? data) {
  if (data is! Map) return const {};
  double? quantity(String key) {
    final raw = data['${key}_100g'];
    final value = raw is num ? raw.toDouble() : decimal(raw?.toString() ?? '');
    return value != null && value.isFinite && value >= 0 ? value : null;
  }

  double? milligrams(String key) {
    final value = quantity(key);
    return value == null ? null : value * 1000;
  }

  final kilojoules = quantity('energy-kj') ?? quantity('energy');
  final facts = <Nutrient, double?>{
    Nutrient.energy:
        quantity('energy-kcal') ??
        (kilojoules == null ? null : kilojoules / 4.184),
    Nutrient.carbs: quantity('carbohydrates'),
    Nutrient.protein: quantity('proteins'),
    Nutrient.fat: quantity('fat'),
    Nutrient.fiber: quantity('fiber'),
    Nutrient.sugars: quantity('sugars'),
    Nutrient.saturatedFat: quantity('saturated-fat'),
    Nutrient.sodium: milligrams('sodium'),
    Nutrient.calcium: milligrams('calcium'),
    Nutrient.iron: milligrams('iron'),
    Nutrient.potassium: milligrams('potassium'),
    Nutrient.vitaminC: milligrams('vitamin-c'),
  };
  final nutrition = <Nutrient, double>{};
  for (final entry in facts.entries) {
    final value = entry.value;
    final max = switch (entry.key.unit) {
      'g' => 100,
      'mg' => 100000,
      _ => 1000,
    };
    if (value != null && value <= max) nutrition[entry.key] = value;
  }
  return nutrition;
}

String? _productText(Object? data) {
  if (data is String && data.trim().isNotEmpty) return data.trim();
  if (data is Map) {
    for (final value in [
      data['zh'],
      data['main'],
      data['en'],
      ...data.values,
    ]) {
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
  }
  if (data is List) {
    final labels = data
        .whereType<String>()
        .map((item) => item.replaceFirst(RegExp(r'^[a-z]{2}:'), '').trim())
        .where((item) => item.isNotEmpty);
    return labels.isEmpty ? null : labels.join(' · ');
  }
  return null;
}
