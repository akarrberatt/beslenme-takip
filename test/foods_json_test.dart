import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// assets/foods/foods_tr.json şema ve veri tutarlılık kontrolü.
///
/// Atwater kuralı: |kcal − (4·protein + 4·karb + 9·yağ)| <= max(%15·kcal, 15 kcal).
/// Mutlak 15 kcal tabanı çok düşük kalorili besinlerde (marul, su) yuvarlama
/// gürültüsünü, [atwaterExempt] ise lif/alkol/baharat gibi Atwater formülünün
/// yapısal olarak tutmadığı kayıtları kapsar (gerekçe raporda).
///
/// Muaf kayıtlar: "karb" alanı lifi içerir ama USDA kcal'i lifi yaklaşık 2 kcal/g
/// sayar (özgül Atwater çarpanları), bu yüzden 4·karb formülü kcal'i aşar. Değerler
/// USDA kaynağından BİREBİR alınmıştır; muafiyet veriyi değil kuralı düzeltir.
/// (alkollu-icecek kategorisi de alkol 7 kcal/g olduğundan ayrıca atlanır.)
const atwaterExempt = {
  // yüksek lifli / baharat / sirke
  'sirke_elma', 'pul_biber', 'karabiber', 'kimyon', 'kakao_tozu',
  // lifli sebze/meyve: USDA FDC 169999, 170459, 167746
  'misir_haslanmis', 'domates_salcasi', 'limon',
};

void main() {
  late List<Map<String, dynamic>> foods;
  late Map<String, dynamic> doc;

  setUpAll(() {
    doc = jsonDecode(File('assets/foods/foods_tr.json').readAsStringSync())
        as Map<String, dynamic>;
    foods = [
      for (final f in doc['besinler'] as List) Map<String, dynamic>.from(f as Map)
    ];
  });

  test('en az 150 besin var', () {
    expect(foods.length, greaterThanOrEqualTo(150));
  });

  test('kimlikler benzersiz ve ASCII (a-z0-9_)', () {
    final ids = foods.map((f) => f['id'] as String).toList();
    expect(ids.toSet().length, ids.length);
    for (final id in ids) {
      expect(RegExp(r'^[a-z0-9_]+$').hasMatch(id), isTrue, reason: id);
    }
  });

  test('zorunlu alanlar dolu ve tipleri doğru', () {
    for (final f in foods) {
      final id = f['id'];
      expect((f['ad'] as String).trim(), isNotEmpty, reason: '$id ad');
      expect((f['kategori'] as String).trim(), isNotEmpty, reason: '$id kategori');
      for (final k in ['kcal', 'protein', 'karb', 'yag']) {
        expect(f[k], isA<num>(), reason: '$id $k');
      }
      expect(f['porsiyonlar'], isA<List>(), reason: '$id porsiyonlar');
    }
  });

  test('her kayıtta kaynak var: USDA FDC kimliği ya da "hesaplanmış: ..."', () {
    for (final f in foods) {
      final src = (f['kaynak'] as String?) ?? '';
      expect(src, isNotEmpty, reason: '${f['id']} kaynak boş');
      final ok = RegExp(r'^USDA FDC \d+').hasMatch(src) ||
          src.startsWith('hesaplanmış:');
      expect(ok, isTrue, reason: '${f['id']}: $src');
    }
  });

  test('negatif değer yok, 100 g için makul üst sınırlar', () {
    for (final f in foods) {
      final id = f['id'];
      for (final k in ['kcal', 'protein', 'karb', 'yag']) {
        expect((f[k] as num) >= 0, isTrue, reason: '$id $k negatif');
      }
      expect((f['kcal'] as num) <= 900, isTrue, reason: '$id kcal > 900');
      final macros =
          (f['protein'] as num) + (f['karb'] as num) + (f['yag'] as num);
      expect(macros <= 100.5, isTrue, reason: '$id makro toplamı $macros');
    }
  });

  test('porsiyonlar: birim adet/porsiyon, gram > 0, ad dolu', () {
    for (final f in foods) {
      for (final s in f['porsiyonlar'] as List) {
        expect(['adet', 'porsiyon'], contains(s['birim']), reason: '${f['id']}');
        expect((s['gram'] as num) > 0, isTrue, reason: '${f['id']} gram');
        expect((s['ad'] as String).trim(), isNotEmpty, reason: '${f['id']} ad');
      }
    }
  });

  test('kcal ile makrolardan hesaplanan enerji tutarlı (Atwater)', () {
    final bad = <String>[];
    for (final f in foods) {
      final id = f['id'] as String;
      if (atwaterExempt.contains(id) || f['kategori'] == 'alkollu-icecek') {
        continue;
      }
      final kcal = (f['kcal'] as num).toDouble();
      final calc = 4 * (f['protein'] as num) +
          4 * (f['karb'] as num) +
          9 * (f['yag'] as num);
      final tol = [0.15 * kcal, 15.0].reduce((a, b) => a > b ? a : b);
      if ((kcal - calc).abs() > tol) {
        bad.add('$id: kcal=$kcal hesap=${calc.toStringAsFixed(1)}');
      }
    }
    expect(bad, isEmpty, reason: bad.join('\n'));
  });

  test('uydurma/gizli değer koruması: muaf listesindeki kimlikler gerçekten var', () {
    final ids = foods.map((f) => f['id']).toSet();
    for (final id in atwaterExempt) {
      expect(ids, contains(id));
    }
  });

  test('Türk mutfağından temel örnekler mevcut', () {
    final ids = foods.map((f) => f['id']).toSet();
    for (final id in [
      'mercimek_corbasi', 'menemen', 'simit', 'ayran', 'baklava',
      'ekmek_beyaz', 'yogurt_tam_yagli', 'peynir_beyaz', 'zeytin_siyah',
    ]) {
      expect(ids, contains(id));
    }
  });
}
