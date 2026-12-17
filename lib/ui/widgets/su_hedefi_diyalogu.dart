import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/settings_repository.dart';
import '../../domain/domain.dart';
import '../format.dart';
import '../strings.dart';

/// Günlük su hedefini değiştirir (diyalog + kaydetme). Onay ekranı ve Ayarlar kullanır.
/// Kaydedilirse true döner.
Future<bool> suHedefiDegistir(BuildContext context, WidgetRef ref) async {
  final mevcut = ref.read(waterGoalProvider);
  final yeni = await showDialog<int>(
    context: context,
    builder: (ctx) => SuHedefiDiyalogu(baslangic: mevcut),
  );
  if (yeni == null || yeni == mevcut) return false;
  try {
    await ref.read(waterGoalProvider.notifier).set(yeni);
    return true;
  } on ValidationException catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.errors.values.first)));
    }
    return false;
  }
}

class SuHedefiDiyalogu extends StatefulWidget {
  const SuHedefiDiyalogu({super.key, required this.baslangic});
  final int baslangic;

  @override
  State<SuHedefiDiyalogu> createState() => SuHedefiDiyaloguState();
}

class SuHedefiDiyaloguState extends State<SuHedefiDiyalogu> {
  static const _adim = 250;
  static const _min = 500;
  static const _max = 6000;
  late int _ml = widget.baslangic;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return AlertDialog(
      title: const Text(S.waterGoalDialog),
      content: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.outlined(
            tooltip: S.decrease,
            onPressed:
                _ml - _adim < _min ? null : () => setState(() => _ml -= _adim),
            icon: const Icon(Icons.remove_rounded),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
          const SizedBox(width: 16),
          Flexible(
            child: Semantics(
              liveRegion: true,
              label: '${fmtInt(_ml)} mililitre',
              child: ExcludeSemantics(
                child: Text('${fmtInt(_ml)} ml', style: tt.headlineSmall),
              ),
            ),
          ),
          const SizedBox(width: 16),
          IconButton.outlined(
            tooltip: S.increase,
            onPressed:
                _ml + _adim > _max ? null : () => setState(() => _ml += _adim),
            icon: const Icon(Icons.add_rounded),
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(S.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ml),
          child: const Text(S.save),
        ),
      ],
    );
  }
}
