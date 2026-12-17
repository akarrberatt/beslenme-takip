import 'package:flutter/material.dart';

import '../../domain/domain.dart';
import '../strings.dart';
import 'common.dart';

/// Besin satırı (bilesenler.md §4). [vurgu] doluysa eşleşen harfler kalın yazılır.
class BesinSatiri extends StatelessWidget {
  const BesinSatiri({
    super.key,
    required this.ad,
    required this.altMetin,
    this.kcalMetni,
    this.ozel = false,
    this.yaklasik = false,
    this.vurgu = '',
    this.sonOge,
    this.onTap,
    this.onLongPress,
    this.secili = false,
    this.minHeight = 56,
  });

  final String ad;
  final String altMetin;
  final String? kcalMetni;
  final bool ozel;
  final bool yaklasik;
  final String vurgu;
  final Widget? sonOge;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool secili;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final scaled = MediaQuery.textScalerOf(context).scale(1) > 1.3;

    final adWidget = Text.rich(
      TextSpan(children: vurguSpans(ad, vurgu, tt.bodyLarge!)),
      maxLines: scaled ? 2 : 1,
      overflow: TextOverflow.ellipsis,
    );

    // Ana alan tek düğme olarak birleşir; [sonOge] (Hızlı ekle, ⋮ menü) AYRI
    // semantics düğmesi kalır — ekran okuyucu ikisini ayrı duyar (B4/B5).
    final ana = MergeSemantics(
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeight),
          child: Padding(
            padding: EdgeInsets.fromLTRB(16, 8, sonOge == null ? 16 : 0, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(child: adWidget),
                          if (ozel) ...[
                            const SizedBox(width: 6),
                            const TextBadge(S.customBadge),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            altMetin,
                            style: tt.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          if (yaklasik) const ApproxTag(),
                        ],
                      ),
                    ],
                  ),
                ),
                if (kcalMetni != null) ...[
                  const SizedBox(width: 8),
                  Text(kcalMetni!, style: tt.titleSmall),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return Material(
      color:
          secili
              ? cs.secondaryContainer.withValues(alpha: 0.4)
              : Colors.transparent,
      child:
          sonOge == null
              ? ana
              : Row(
                children: [
                  Expanded(child: ana),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: sonOge!,
                  ),
                ],
              ),
    );
  }
}

/// [text] içinde [query] sözcüklerini (Türkçe harf duyarsız) bulup kalın yapar.
List<InlineSpan> vurguSpans(String text, String query, TextStyle base) {
  final tokens =
      foldTr(query).split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  final folded = foldTr(text);
  if (tokens.isEmpty || folded.length != text.length) {
    return [TextSpan(text: text, style: base)];
  }
  final bold = List<bool>.filled(text.length, false);
  for (final t in tokens) {
    var from = 0;
    while (true) {
      final i = folded.indexOf(t, from);
      if (i < 0) break;
      for (var k = i; k < i + t.length; k++) {
        bold[k] = true;
      }
      from = i + t.length;
    }
  }
  final spans = <InlineSpan>[];
  var start = 0;
  for (var i = 1; i <= text.length; i++) {
    if (i == text.length || bold[i] != bold[start]) {
      spans.add(
        TextSpan(
          text: text.substring(start, i),
          style:
              bold[start] ? base.copyWith(fontWeight: FontWeight.w700) : base,
        ),
      );
      start = i;
    }
  }
  return spans;
}
