import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/domain.dart';
import '../format.dart';
import '../providers/ui_providers.dart';
import '../strings.dart';
import '../widgets/common.dart';
import 'gun_gorunumu.dart';

/// Geçmişten açılan gün detayı: bugünle aynı gövde, geri okuyla.
class GunDetayiEkrani extends ConsumerWidget {
  const GunDetayiEkrani({super.key, required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = dateOnly(day);
    final today = ref.watch(todayProvider);
    final gelecek = d.isAfter(today);
    return Scaffold(
      appBar: AppBar(
        titleSpacing: baslikBosluk(context, geri: true),
        title: Semantics(header: true, child: Text(fmtDayTitle(d))),
      ),
      body:
          gelecek
              ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(S.futureDay, textAlign: TextAlign.center),
                ),
              )
              : ContentWidth(child: GunGorunumu(day: d)),
    );
  }
}
