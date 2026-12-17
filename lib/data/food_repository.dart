import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:hive_ce/hive.dart';

import '../domain/domain.dart';
import 'app_storage.dart';

/// Paket içi besin veritabanının asset yolu.
const foodsAssetPath = 'assets/foods/foods_tr.json';

Future<String> _defaultAssetLoader() => rootBundle.loadString(foodsAssetPath);

/// Paket içi besinler (salt okunur) + kullanıcının özel besinleri.
///
/// Kullanmadan önce [load] çağrılmalı (bootstrap yapar); sonrası senkron.
class FoodRepository {
  FoodRepository(this._customBox, {Future<String> Function()? loadAsset})
      : _loadAsset = loadAsset ?? _defaultAssetLoader;

  final Box<String> _customBox;
  final Future<String> Function() _loadAsset;

  List<Food> _builtIn = const [];
  List<Food> _custom = const [];
  final Map<String, Food> _byId = {};
  final Map<String, String> _folded = {};
  bool _loaded = false;

  bool get isLoaded => _loaded;

  /// Asset'i okuyup özel besinleri yükler. Bozuk bir paket kaydında hata fırlatır.
  Future<void> load() async {
    final doc = jsonDecode(await _loadAsset()) as Map<String, dynamic>;
    _builtIn = [
      for (final j in (doc['besinler'] as List))
        Food.fromJson(Map<String, dynamic>.from(j as Map)),
    ];
    _loaded = true;
    reloadCustom();
  }

  /// Özel besinleri kutudan yeniden okur (içe aktarma/sıfırlama sonrası).
  void reloadCustom() {
    final list = <Food>[];
    for (final raw in _customBox.values) {
      try {
        final f = Food.fromJson(
            Map<String, dynamic>.from(jsonDecode(raw) as Map));
        list.add(Food(
          id: f.id,
          name: f.name,
          kcal: f.kcal,
          protein: f.protein,
          carbs: f.carbs,
          fat: f.fat,
          servings: f.servings,
          source: f.source.isEmpty ? 'kullanıcı tanımlı' : f.source,
          category: f.category.isEmpty ? 'ozel' : f.category,
          isCustom: true,
        ));
      } on Object {
        // bozuk kaydı atla
      }
    }
    list.sort((a, b) => foldTr(a.name).compareTo(foldTr(b.name)));
    _custom = list;
    _byId
      ..clear()
      ..addEntries(_builtIn.map((f) => MapEntry(f.id, f)))
      ..addEntries(_custom.map((f) => MapEntry(f.id, f)));
    _folded
      ..clear()
      ..addEntries(
          [..._builtIn, ..._custom].map((f) => MapEntry(f.id, foldTr(f.name))));
  }

  void _ensureLoaded() {
    if (!_loaded) {
      throw StateError('FoodRepository.load() çağrılmadı');
    }
  }

  /// Paket içi + özel besinlerin tamamı (özel olanlar sonda).
  List<Food> get all {
    _ensureLoaded();
    return [..._builtIn, ..._custom];
  }

  List<Food> get builtIn {
    _ensureLoaded();
    return _builtIn;
  }

  List<Food> get customFoods {
    _ensureLoaded();
    return _custom;
  }

  Food? byId(String id) {
    _ensureLoaded();
    return _byId[id];
  }

  /// Türkçe karakter duyarsız arama (ı/i, ş/s, ğ/g, ü/u, ö/o, ç/c; büyük/küçük harf
  /// fark etmez). Sorgudaki her sözcük adın içinde geçmeli. Sıralama: ad sorguyla
  /// başlayanlar, sözcük başı eşleşenler, sonra diğerleri; eşitlikte kısa ad önde.
  /// Boş sorgu boş liste döner.
  List<Food> search(String query, {int limit = 50}) {
    _ensureLoaded();
    final tokens =
        foldTr(query).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return const [];
    final q = tokens.join(' ');
    final scored = <(int, Food)>[];
    for (final f in [..._builtIn, ..._custom]) {
      final name = _folded[f.id]!;
      if (!tokens.every(name.contains)) continue;
      final int score;
      if (name.startsWith(q)) {
        score = 0;
      } else if (tokens.every((t) => name.startsWith(t) || name.contains(' $t'))) {
        score = 1;
      } else {
        score = 2;
      }
      scored.add((score, f));
    }
    scored.sort((a, b) {
      final c = a.$1.compareTo(b.$1);
      if (c != 0) return c;
      final l = a.$2.name.length.compareTo(b.$2.name.length);
      if (l != 0) return l;
      return foldTr(a.$2.name).compareTo(foldTr(b.$2.name));
    });
    return [for (final s in scored.take(limit)) s.$2];
  }

  /// Özel besin ekler/günceller. [food.id] boşsa yeni kimlik atanır.
  /// Geçersizse [ValidationException] fırlatır. Kaydedilen besini döner.
  Future<Food> saveCustom(Food food) async {
    _ensureLoaded();
    final withId = Food(
      id: food.id.trim().isEmpty ? newId('ozel_') : food.id,
      name: food.name.trim(),
      kcal: food.kcal,
      protein: food.protein,
      carbs: food.carbs,
      fat: food.fat,
      servings: food.servings,
      source: 'kullanıcı tanımlı',
      category: 'ozel',
      isCustom: true,
    );
    final errors = withId.validate();
    if (errors.isNotEmpty) throw ValidationException(errors);
    if (_builtIn.any((f) => f.id == withId.id)) {
      throw ValidationException({'id': 'Bu kimlik paket içi bir besine ait'});
    }
    await _customBox.put(withId.id, jsonEncode(withId.toJson()));
    reloadCustom();
    return withId;
  }

  /// Özel besini siler. Günlükte kullanılmışsa o kayıtların besin değeri 0 sayılır.
  Future<void> deleteCustom(String id) async {
    _ensureLoaded();
    await _customBox.delete(id);
    reloadCustom();
  }

  /// İçe aktarma: özel besinlerin tamamını [foods] ile değiştirir.
  Future<void> replaceCustom(List<Food> foods) async {
    _ensureLoaded();
    await _customBox.clear();
    for (final f in foods) {
      await _customBox.put(f.id, jsonEncode(f.toJson()));
    }
    reloadCustom();
  }
}
