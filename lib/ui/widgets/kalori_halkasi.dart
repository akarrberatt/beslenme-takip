import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../format.dart';
import '../strings.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Kalori halkası (bilesenler.md §1): iz + `primary` yay; aşımda 2. tur `tertiary`.
/// [alinan] / [hedef] kcal. [ilkAcilis] true ise yay 0'dan dolar (A1, oturumda bir kez).
class KaloriHalkasi extends StatelessWidget {
  const KaloriHalkasi({
    super.key,
    required this.alinan,
    required this.hedef,
    this.size = 132,
    this.ilkAcilis = false,
    this.yukleniyor = false,
  });

  final double alinan;
  final double hedef;
  final double size;
  final bool ilkAcilis;
  final bool yukleniyor;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final oran = hedef <= 0 ? 0.0 : (alinan / hedef).clamp(0.0, 2.0);
    final kalan = hedef - alinan;
    final asildi = kalan < 0;
    final stroke = size >= 120 ? 14.0 : 10.0;
    final sayiRengi = asildi ? cs.tertiary : cs.onSurface;

    final label =
        yukleniyor
            ? 'Kalori yükleniyor'
            : asildi
            ? 'Kalori. Hedef ${fmtInt(hedef)}, alınan ${fmtInt(alinan)}, ${fmtInt(-kalan)} kilokalori fazla'
            : 'Kalori. Hedef ${fmtInt(hedef)}, alınan ${fmtInt(alinan)}, kalan ${fmtInt(kalan)} kilokalori';

    return Semantics(
      label: label,
      container: true,
      child: ExcludeSemantics(
        child: SizedBox(
          width: size,
          height: size,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: ilkAcilis ? 0 : oran, end: oran),
            duration: sure(
              context,
              Duration(milliseconds: ilkAcilis ? 900 : 500),
            ),
            curve: Curves.easeOutCubic,
            builder:
                (context, animOran, _) => CustomPaint(
                  painter: _HalkaPainter(
                    oran: yukleniyor ? 0 : animOran,
                    iz: cs.secondaryContainer,
                    dolgu: cs.primary,
                    asim: cs.tertiary,
                    stroke: stroke,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (yukleniyor)
                          Text('—', style: tt.displaySmall)
                        else
                          // 4 haneli sayı (ör. 2.340) halka çizgisine değmesin: iç çapın
                          // içinde kalacak şekilde, gerekirse küçülerek sığar.
                          SizedBox(
                            width: size - 2 * stroke - 24,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: AnimatedNumber(
                                value: asildi ? -kalan : kalan,
                                style:
                                    size >= 120
                                        ? tt.displaySmall!
                                        : tt.headlineSmall!.copyWith(
                                          fontWeight: FontWeight.w700,
                                          fontFeatures: tabularFigures,
                                        ),
                                color: sayiRengi,
                              ),
                            ),
                          ),
                        Text(
                          asildi ? S.kcalOver : S.kcalLeft,
                          style: tt.labelMedium?.copyWith(
                            color: asildi ? cs.tertiary : cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ),
        ),
      ),
    );
  }
}

class _HalkaPainter extends CustomPainter {
  _HalkaPainter({
    required this.oran,
    required this.iz,
    required this.dolgu,
    required this.asim,
    required this.stroke,
  });

  final double oran;
  final Color iz;
  final Color dolgu;
  final Color asim;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    Paint p(Color c) =>
        Paint()
          ..color = c
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round;
    const start = -math.pi / 2;
    canvas.drawArc(rect, 0, math.pi * 2, false, p(iz));
    if (oran <= 0) return;
    final first = oran.clamp(0.0, 1.0);
    if (first >= 0.9999) {
      canvas.drawArc(rect, 0, math.pi * 2, false, p(dolgu));
    } else {
      canvas.drawArc(rect, start, math.pi * 2 * first, false, p(dolgu));
    }
    if (oran > 1) {
      final second = (oran - 1).clamp(0.0, 1.0);
      canvas.drawArc(rect, start, math.pi * 2 * second, false, p(asim));
    }
  }

  @override
  bool shouldRepaint(_HalkaPainter o) =>
      o.oran != oran || o.iz != iz || o.dolgu != dolgu || o.asim != asim;
}
