import 'package:flutter/material.dart';

import '../format.dart';
import '../strings.dart';

/// Makro çubuğu (bilesenler.md §2). Aşımda çubuk dolu kalır, sağ uçta `tertiary` nokta
/// ve "+12 g" etiketi görünür; çubuk rengi değişmez.
class MakroCubugu extends StatelessWidget {
  const MakroCubugu({
    super.key,
    required this.ad,
    required this.alinan,
    required this.hedef,
    required this.renk,
  });

  final String ad;
  final double alinan;
  final double hedef;
  final Color renk;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final oran = hedef <= 0 ? 0.0 : (alinan / hedef).clamp(0.0, 1.0);
    final asim = hedef > 0 && alinan > hedef ? alinan - hedef : 0.0;

    return Semantics(
      label: '$ad, ${fmtInt(alinan)} gram, hedef ${fmtInt(hedef)} gram'
          '${asim > 0 ? ', ${fmtInt(asim)} gram fazla' : ''}',
      container: true,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(ad,
                        style: tt.labelMedium?.copyWith(color: renk),
                        overflow: TextOverflow.ellipsis),
                  ),
                  Text('${fmtInt(alinan)} / ${fmtInt(hedef)} g',
                      style: tt.labelMedium?.copyWith(color: cs.onSurface)),
                  if (asim > 0) ...[
                    const SizedBox(width: 6),
                    Text(S.macroOver(fmtInt(asim)),
                        style: tt.labelMedium?.copyWith(color: cs.tertiary)),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                height: 8,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: oran, end: oran),
                  duration: sure(context, const Duration(milliseconds: 400)),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => LayoutBuilder(
                    builder: (context, c) => Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Container(
                          width: c.maxWidth * v,
                          decoration: BoxDecoration(
                            color: renk,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        if (asim > 0)
                          Positioned(
                            right: 0,
                            top: 0,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                  color: cs.tertiary, shape: BoxShape.circle),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
