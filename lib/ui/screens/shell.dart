import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../strings.dart';

/// Alt gezinme çubuğu: Bugün · Geçmiş · Ayarlar (yalnız bu üç sekmede görünür).
class Kabuk extends StatelessWidget {
  const Kabuk({super.key, required this.shell});
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (i) =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.today_outlined),
            selectedIcon: Icon(Icons.today_rounded),
            label: S.navToday,
          ),
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights_rounded),
            label: S.navHistory,
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: S.navSettings,
          ),
        ],
      ),
    );
  }
}
