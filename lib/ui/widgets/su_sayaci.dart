import 'package:flutter/material.dart';

import '../../domain/domain.dart';
import '../format.dart';
import '../strings.dart';
import '../theme/app_colors.dart';

/// Su sayacı (bilesenler.md §6): 250 ml'lik bardaklar, "+250 ml" ve "−" düğmeleri.
/// Yalnız sunum: yeni toplam [onDegis] ile bildirilir, kayıt yazmayı üst katman yapar.
class SuSayaci extends StatelessWidget {
  const SuSayaci({
    super.key,
    required this.ml,
    required this.hedefMl,
    required this.onDegis,
    this.bardakMl = 250,
  });

  final int ml;
  final int hedefMl;
  final int bardakMl;
  final ValueChanged<int> onDegis;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final br = context.besin;
    final bardakSayisi = (hedefMl / bardakMl).ceil().clamp(1, 40);
    final tamam = ml >= hedefMl;
    final asim = ml > hedefMl ? ml - hedefMl : 0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.water_drop_rounded, size: 20, color: br.su),
                const SizedBox(width: 8),
                Text(S.water, style: tt.titleMedium),
                const Spacer(),
                if (tamam && asim == 0) ...[
                  Icon(Icons.check_circle_rounded, size: 20, color: br.su),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      S.waterGoalDone,
                      style: tt.labelMedium?.copyWith(color: br.su),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            // Bardaklar tek satıra sığacak kadar daralır (360 dp'de 8 bardak 7+1 sarmasın).
            LayoutBuilder(
              builder: (context, c) {
                final kutu = (c.maxWidth / bardakSayisi).floorToDouble().clamp(
                  30.0,
                  40.0,
                );
                return Wrap(
                  spacing: 0,
                  runSpacing: 0,
                  children: [
                    for (var i = 0; i < bardakSayisi; i++)
                      _Bardak(
                        genislik: kutu,
                        index: i,
                        doluluk: ((ml - i * bardakMl) / bardakMl).clamp(
                          0.0,
                          1.0,
                        ),
                        onTap: () {
                          // Dolu son bardağa tekrar dokunmak bir azaltır.
                          final hedef = (i + 1) * bardakMl;
                          final sonDolu = ml == hedef;
                          onDegis(sonDolu ? i * bardakMl : hedef);
                        },
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 4),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Semantics(
                  label: '${fmtInt(ml)} / ${fmtInt(hedefMl)} mililitre',
                  child: ExcludeSemantics(
                    child: Text(
                      '${fmtInt(ml)} / ${fmtInt(hedefMl)} ml',
                      style: tt.titleSmall?.copyWith(color: br.su),
                    ),
                  ),
                ),
                if (asim > 0)
                  Text(
                    S.waterOver(asim),
                    style: tt.labelMedium?.copyWith(color: cs.tertiary),
                  ),
              ],
            ),
            if (ml == 0) ...[
              const SizedBox(height: 2),
              Text(
                S.waterEmptyHint,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: S.waterLess,
                  onPressed:
                      ml <= 0
                          ? null
                          : () => onDegis((ml - bardakMl).clamp(0, ml)),
                  icon: const Icon(Icons.remove_rounded),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  // Günlük üst sınır (10.000 ml): aşılınca düğme pasif + açıklama.
                  onPressed:
                      ml + bardakMl > WaterLog.maxDayMl
                          ? null
                          : () => onDegis(ml + bardakMl),
                  child: const Text(S.waterMore),
                ),
              ],
            ),
            if (ml + bardakMl > WaterLog.maxDayMl) ...[
              const SizedBox(height: 4),
              Text(
                S.waterMaxNote,
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bardak extends StatelessWidget {
  const _Bardak({
    required this.index,
    required this.doluluk,
    required this.onTap,
    this.genislik = 40,
  });

  final double genislik;

  final int index;
  final double doluluk;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final br = context.besin;
    final cs = Theme.of(context).colorScheme;
    final durum =
        doluluk >= 1
            ? S.glassFull
            : doluluk > 0
            ? S.glassHalf
            : S.glassEmpty;
    return Semantics(
      label: S.glassLabel(index + 1, durum),
      button: true,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: genislik,
            height: 48,
            child: Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: doluluk, end: doluluk),
                duration: sure(context, const Duration(milliseconds: 350)),
                curve: Curves.easeInOut,
                builder:
                    (context, f, _) => SizedBox(
                      width: genislik - 8,
                      height: 40,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.local_drink_outlined,
                            size: genislik - 8,
                            color: cs.outline,
                          ),
                          ClipRect(
                            clipper: _DolulukClipper(f),
                            child: Icon(
                              Icons.local_drink_rounded,
                              size: genislik - 8,
                              color: br.su,
                            ),
                          ),
                        ],
                      ),
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Alttan yukarı [f] oranında kırpar.
class _DolulukClipper extends CustomClipper<Rect> {
  _DolulukClipper(this.f);
  final double f;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, size.height * (1 - f), size.width, size.height * f);

  @override
  bool shouldReclip(_DolulukClipper o) => o.f != f;
}
