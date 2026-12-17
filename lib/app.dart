import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'data/settings_repository.dart';
import 'ui/providers/ui_providers.dart';
import 'ui/reduced_motion.dart';
import 'ui/router.dart';
import 'ui/strings.dart';
import 'ui/theme/app_theme.dart';

class BeslenmeTakipApp extends ConsumerStatefulWidget {
  const BeslenmeTakipApp({super.key});

  @override
  ConsumerState<BeslenmeTakipApp> createState() => _BeslenmeTakipAppState();
}

class _BeslenmeTakipAppState extends ConsumerState<BeslenmeTakipApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Uyku/arka plandan dönünce gün değişmiş olabilir.
    if (state == AppLifecycleState.resumed) {
      ref.read(todayProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(themeModeProvider);
    return MaterialApp.router(
      title: S.appTitle,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: switch (mode) {
        AppThemeMode.system => ThemeMode.system,
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
      },
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      // Web'de `prefers-reduced-motion: reduce` → tüm animasyonlar kapalı (B1).
      builder: (context, child) => ValueListenableBuilder<bool>(
        valueListenable: reducedMotion,
        child: child,
        builder: (context, reduce, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              disableAnimations: media.disableAnimations || reduce,
            ),
            child: child ?? const SizedBox.shrink(),
          );
        },
      ),
    );
  }
}
