import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../format.dart';
import '../providers/ui_providers.dart';
import '../strings.dart';
import '../widgets/common.dart';
import 'gun_gorunumu.dart';

class BugunEkrani extends ConsumerWidget {
  const BugunEkrani({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 72,
        titleSpacing: baslikBosluk(context),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(header: true, child: const Text(S.todayTitle)),
            Text(
              fmtDayLong(today),
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
      body: ContentWidth(child: GunGorunumu(day: today, bugun: true)),
    );
  }
}
