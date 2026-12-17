import 'package:beslenme_takip/domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  group('foldTr', () {
    test('Türkçe harfleri ASCII karşılığına indirir, büyük/küçük harf eşitler', () {
      expect(foldTr('ÇAĞRI ŞÖLEN ÜZÜM'), 'cagri solen uzum');
      expect(foldTr('çağrı şölen üzüm'), 'cagri solen uzum');
      expect(foldTr('Iğdır İncir ınır'), 'igdir incir inir');
    });
    test('boş metin', () => expect(foldTr(''), ''));
  });

  group('FoodRepository.search', () {
    late TestEnv env;
    setUp(() async => env = await TestEnv.create());
    tearDown(() => env.dispose());

    List<String> ids(String q) => [for (final f in env.foods.search(q)) f.id];

    test('aksansız yazım aksanlı besini bulur', () {
      expect(ids('cavdar'), contains('ekmek_cavdar'));
      expect(ids('sutlac'), contains('sutlac'));
      expect(ids('kasarli'), contains('kasarli_tost'));
      expect(ids('coban'), contains('coban_salatasi'));
    });

    test('aksanlı yazım da bulur', () {
      expect(ids('çavdar'), contains('ekmek_cavdar'));
      expect(ids('sütlaç'), contains('sutlac'));
      expect(ids('ÇOBAN'), contains('coban_salatasi'));
    });

    test('ı / İ / I tuzağı: "ıspanak", "Ispanak", "ISPANAK", "ispanak"', () {
      for (final q in ['ıspanak', 'Ispanak', 'ISPANAK', 'ispanak']) {
        expect(ids(q), contains('ispanak_cig'), reason: q);
      }
      for (final q in ['incir', 'İNCİR', 'İncir', 'INCIR']) {
        expect(ids(q), contains('incir_taze'), reason: q);
      }
    });

    test('çok sözcüklü sorguda tüm sözcükler eşleşmeli', () {
      final r = ids('mercimek corbasi');
      expect(r, contains('mercimek_corbasi'));
      expect(r, isNot(contains('ezogelin_corbasi')));
    });

    test('ad ile başlayanlar önce gelir', () {
      final r = env.foods.search('elma');
      expect(r.first.name.toLowerCase().startsWith('elma'), isTrue);
    });

    test('boş / yalnız boşluk sorgusu boş liste', () {
      expect(env.foods.search(''), isEmpty);
      expect(env.foods.search('   '), isEmpty);
    });

    test('olmayan besin boş liste', () {
      expect(env.foods.search('zzzxqw'), isEmpty);
    });

    test('limit uygulanır', () {
      expect(env.foods.search('a', limit: 5).length, lessThanOrEqualTo(5));
    });

    test('özel besin eklenince aramada çıkar, silinince çıkmaz', () async {
      final saved = await env.foods.saveCustom(Food.custom(
        id: '',
        name: 'Annemin Şekerpâresi',
        kcal: 350,
        protein: 4,
        carbs: 55,
        fat: 12,
        servings: const [
          Serving(unit: FoodUnit.piece, name: '1 adet', grams: 40),
        ],
      ));
      expect(saved.isCustom, isTrue);
      expect(saved.id, isNotEmpty);
      expect(ids('sekerpare'), contains(saved.id));
      expect(env.foods.byId(saved.id)?.name, 'Annemin Şekerpâresi');
      await env.foods.deleteCustom(saved.id);
      expect(ids('sekerpare'), isNot(contains(saved.id)));
    });

    test('geçersiz özel besin reddedilir, kaydedilmez', () async {
      expect(
          () => env.foods.saveCustom(Food.custom(
              id: '', name: '', kcal: 100, protein: 1, carbs: 1, fat: 1)),
          throwsA(isA<ValidationException>()));
      expect(
          () => env.foods.saveCustom(Food.custom(
              id: '', name: 'Eksi', kcal: -5, protein: 1, carbs: 1, fat: 1)),
          throwsA(isA<ValidationException>()));
      expect(env.foods.customFoods, isEmpty);
    });

    test('paket içi besinle aynı kimlik reddedilir', () {
      expect(
          () => env.foods.saveCustom(Food.custom(
              id: 'elma', name: 'Sahte elma', kcal: 1, protein: 0, carbs: 0, fat: 0)),
          throwsA(isA<ValidationException>()));
    });

    test('özel besin kapanıp açılınca kalıcı', () async {
      final saved = await env.foods.saveCustom(Food.custom(
          id: 'ozel_x', name: 'Kalıcı besin', kcal: 100, protein: 5, carbs: 10, fat: 2));
      env.foods.reloadCustom();
      expect(env.foods.byId(saved.id), isNotNull);
    });
  });
}
