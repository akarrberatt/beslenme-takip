import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/providers.dart';
import '../domain/domain.dart';
import 'providers/ui_providers.dart';
import 'screens/ayarlar_ekrani.dart';
import 'screens/besin_ekle_ekrani.dart';
import 'screens/bugun_ekrani.dart';
import 'screens/gecmis_ekrani.dart';
import 'screens/gun_detayi_ekrani.dart';
import 'screens/onboarding_ekrani.dart';
import 'screens/ozel_besin_ekrani.dart';
import 'screens/shell.dart';

/// Gezinme go_router ile: adres tabanlı olduğundan web'de yenileme ve geri tuşu
/// doğal çalışır; `StatefulShellRoute` her sekmenin kaydırma/durumunu korur.
///
/// İlk açılış kuralı: profil yoksa her adres `/onboarding`'e yönlenir; profil
/// kaydedilince (ve 3. adım bitince) `/bugun`'a geçilir. Verileri sıfırlamak
/// profili sildiğinden aynı yönlendirme otomatik olarak ilk açılışa döner.
final routerProvider = Provider<GoRouter>((ref) {
  final tick = ValueNotifier<int>(0);
  ref.listen(profileProvider, (_, __) => tick.value++);
  ref.onDispose(tick.dispose);

  final router = GoRouter(
    initialLocation: '/bugun',
    refreshListenable: tick,
    redirect: (context, state) {
      final profile = ref.read(profileProvider);
      final path = state.uri.path;
      if (profile == null) return path == '/onboarding' ? null : '/onboarding';
      if (path == '/onboarding' && !ref.read(onboardingActiveProvider)) {
        return '/bugun';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingEkrani(),
      ),
      GoRoute(
        path: '/profil-duzenle',
        builder: (_, __) =>
            const OnboardingEkrani(mode: OnboardingMode.editProfile),
      ),
      GoRoute(
        path: '/hedef-duzenle',
        builder: (_, __) =>
            const OnboardingEkrani(mode: OnboardingMode.editGoal),
      ),
      GoRoute(
        path: '/ekle',
        builder: (_, state) {
          final q = state.uri.queryParameters;
          final meal = MealType.values.firstWhere(
            (m) => m.name == q['ogun'],
            orElse: () => MealType.breakfast,
          );
          return BesinEkleEkrani(meal: meal, day: _gun(q['gun']));
        },
      ),
      GoRoute(
        path: '/ozel-besin',
        builder: (_, state) => OzelBesinEkrani(
          editId: state.uri.queryParameters['id'],
          initialName: state.uri.queryParameters['ad'],
        ),
      ),
      GoRoute(
        path: '/gun/:tarih',
        builder: (_, state) =>
            GunDetayiEkrani(day: _gun(state.pathParameters['tarih'])),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, __, shell) => Kabuk(shell: shell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/bugun', builder: (_, __) => const BugunEkrani()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/gecmis', builder: (_, __) => const GecmisEkrani()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(
                path: '/ayarlar', builder: (_, __) => const AyarlarEkrani()),
          ]),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Adresteki `yyyy-MM-dd`; bozuksa bugün.
DateTime _gun(String? key) {
  if (key == null) return dateOnly(DateTime.now());
  try {
    return parseDayKey(key);
  } catch (_) {
    return dateOnly(DateTime.now());
  }
}
