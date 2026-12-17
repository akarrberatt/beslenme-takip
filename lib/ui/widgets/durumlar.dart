import 'package:flutter/material.dart';

import '../strings.dart';

/// Boş durum: başlık = durum, açıklama = ne yapılacağı, eylem = tek fiil.
class BosDurum extends StatelessWidget {
  const BosDurum({
    super.key,
    required this.ikon,
    required this.baslik,
    required this.aciklama,
    this.eylemMetni,
    this.onEylem,
  });

  final IconData ikon;
  final String baslik;
  final String aciklama;
  final String? eylemMetni;
  final VoidCallback? onEylem;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                      color: cs.secondaryContainer, shape: BoxShape.circle),
                  child: Icon(ikon, size: 48, color: cs.onSecondaryContainer),
                ),
              ),
              const SizedBox(height: 16),
              Text(baslik,
                  style: tt.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(aciklama,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  textAlign: TextAlign.center),
              if (eylemMetni != null) ...[
                const SizedBox(height: 16),
                FilledButton.tonal(onPressed: onEylem, child: Text(eylemMetni!)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Hata durumu: ne oldu + ne yapılabilir; özür ve teknik kod yok.
class HataDurumu extends StatelessWidget {
  const HataDurumu({
    super.key,
    required this.baslik,
    required this.aciklama,
    required this.onTekrarDene,
  });

  final String baslik;
  final String aciklama;
  final VoidCallback onTekrarDene;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 280),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                      color: cs.errorContainer, shape: BoxShape.circle),
                  child: Icon(Icons.error_outline_rounded,
                      size: 48, color: cs.onErrorContainer),
                ),
              ),
              const SizedBox(height: 16),
              Text(baslik, style: tt.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(aciklama,
                  style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton.tonal(
                  onPressed: onTekrarDene, child: const Text(S.retry)),
            ],
          ),
        ),
      ),
    );
  }
}
