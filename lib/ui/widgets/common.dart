import 'package:flutter/material.dart';

import '../format.dart';
import '../strings.dart';

/// ≥ 600 dp genişlikte içeriği 600 dp ortada sütunla sınırlar (akis.md §7).
class ContentWidth extends StatelessWidget {
  const ContentWidth({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: child,
    ),
  );
}

/// Geniş ekranda (≥ 600 dp) içerik 600 dp ortalı sütunda durur; AppBar başlığı da
/// aynı sütunun sol kenarına hizalansın diye [AppBar.titleSpacing] değeri.
/// [geri] true ise başlıktan önce 56 dp'lik geri düğmesi vardır.
double baslikBosluk(BuildContext context, {bool geri = false}) {
  final w = MediaQuery.sizeOf(context).width;
  final sutunSol = w > 600 ? (w - 600) / 2 : 0.0;
  final v = sutunSol + 16 - (geri ? 56 : 0);
  return v < NavigationToolbar.kMiddleSpacing
      ? NavigationToolbar.kMiddleSpacing
      : v;
}

/// Sayı değişince sayarak akar (A3). Hareket azaltmada doğrudan yeni değer.
class AnimatedNumber extends StatelessWidget {
  const AnimatedNumber({
    super.key,
    required this.value,
    this.style,
    this.format = fmtInt,
    this.suffix = '',
    this.prefix = '',
    this.color,
    this.milliseconds = 400,
  });

  final double value;
  final int milliseconds;
  final TextStyle? style;
  final String Function(num) format;
  final String prefix;
  final String suffix;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: value, end: value),
      duration: sure(context, Duration(milliseconds: milliseconds)),
      curve: Curves.easeOutCubic,
      builder:
          (context, v, _) => Text(
            '$prefix${format(v)}$suffix',
            style: (style ?? DefaultTextStyle.of(context).style).copyWith(
              color: color,
            ),
          ),
    );
  }
}

/// Küçük "yaklaşık" etiketi: hesaplanmış tarif / porsiyon gramajları için.
class ApproxTag extends StatelessWidget {
  const ApproxTag({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: S.approxHint,
      triggerMode: TooltipTriggerMode.tap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          S.approx,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
      ),
    );
  }
}

/// Metin rozeti ("Özel"): renk tek başına bilgi taşımaz.
class TextBadge extends StatelessWidget {
  const TextBadge(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: cs.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: Theme.of(
          context,
        ).textTheme.labelMedium?.copyWith(color: cs.onSecondaryContainer),
      ),
    );
  }
}

/// Bilgi bandı (ikon + metin). [tone] hata dışında kullanılır; hedef aşımı mor.
class InfoBand extends StatelessWidget {
  const InfoBand({
    super.key,
    required this.text,
    this.icon = Icons.info_outline_rounded,
    this.background,
    this.foreground,
  });

  final String text;
  final IconData icon;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = foreground ?? cs.onSurface;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: background ?? cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: fg),
            ),
          ),
        ],
      ),
    );
  }
}
