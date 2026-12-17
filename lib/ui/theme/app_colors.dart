import 'package:flutter/material.dart';

/// "Çini sofrası" renk şemaları (docs/design/BESLENME/tokens.md §1).
/// Hex değerleri tasarımdaki kontrast tablosuyla birebirdir; `fromSeed` KULLANILMAZ.
const ColorScheme lightScheme = ColorScheme(
  brightness: Brightness.light,
  primary: Color(0xFF00656B),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFB8EBEF),
  onPrimaryContainer: Color(0xFF002022),
  secondary: Color(0xFF4A6365),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFCDE7E9),
  onSecondaryContainer: Color(0xFF051F21),
  tertiary: Color(0xFF6A4A8A),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFEBDDFF),
  onTertiaryContainer: Color(0xFF25103F),
  error: Color(0xFFBA1A1A),
  onError: Color(0xFFFFFFFF),
  errorContainer: Color(0xFFFFDAD6),
  onErrorContainer: Color(0xFF410002),
  surface: Color(0xFFF6FAFA),
  onSurface: Color(0xFF171D1E),
  onSurfaceVariant: Color(0xFF3F4949),
  surfaceContainerLowest: Color(0xFFFFFFFF),
  surfaceContainerLow: Color(0xFFF0F4F4),
  surfaceContainer: Color(0xFFEAEFEF),
  surfaceContainerHigh: Color(0xFFE4E9E9),
  surfaceContainerHighest: Color(0xFFDEE3E3),
  outline: Color(0xFF6F7979),
  outlineVariant: Color(0xFFBFC8C9),
  inverseSurface: Color(0xFF2C3131),
  onInverseSurface: Color(0xFFEDF2F2),
  inversePrimary: Color(0xFF82D3D9),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
);

const ColorScheme darkScheme = ColorScheme(
  brightness: Brightness.dark,
  primary: Color(0xFF82D3D9),
  onPrimary: Color(0xFF00363A),
  primaryContainer: Color(0xFF004F54),
  onPrimaryContainer: Color(0xFF9EF0F6),
  secondary: Color(0xFFB1CBCD),
  onSecondary: Color(0xFF1C3436),
  secondaryContainer: Color(0xFF324B4D),
  onSecondaryContainer: Color(0xFFCDE7E9),
  tertiary: Color(0xFFD6BDF7),
  onTertiary: Color(0xFF3A1F5C),
  tertiaryContainer: Color(0xFF523575),
  onTertiaryContainer: Color(0xFFEBDDFF),
  error: Color(0xFFFFB4AB),
  onError: Color(0xFF690005),
  errorContainer: Color(0xFF93000A),
  onErrorContainer: Color(0xFFFFDAD6),
  surface: Color(0xFF0E1415),
  onSurface: Color(0xFFDDE3E3),
  onSurfaceVariant: Color(0xFFBFC8C9),
  surfaceContainerLowest: Color(0xFF090F10),
  surfaceContainerLow: Color(0xFF161D1D),
  surfaceContainer: Color(0xFF1A2121),
  surfaceContainerHigh: Color(0xFF252B2C),
  surfaceContainerHighest: Color(0xFF303637),
  outline: Color(0xFF899393),
  outlineVariant: Color(0xFF3F4949),
  inverseSurface: Color(0xFFDDE3E3),
  onInverseSurface: Color(0xFF2C3131),
  inversePrimary: Color(0xFF00656B),
  shadow: Color(0xFF000000),
  scrim: Color(0xFF000000),
);

/// Besin renkleri (nar, safran, zeytin, su mavisi) — tokens.md §1.4.
@immutable
class BesinRenkleri extends ThemeExtension<BesinRenkleri> {
  const BesinRenkleri({
    required this.protein,
    required this.proteinContainer,
    required this.onProteinContainer,
    required this.karb,
    required this.karbContainer,
    required this.onKarbContainer,
    required this.yag,
    required this.yagContainer,
    required this.onYagContainer,
    required this.su,
    required this.suContainer,
    required this.onSuContainer,
  });

  final Color protein, proteinContainer, onProteinContainer;
  final Color karb, karbContainer, onKarbContainer;
  final Color yag, yagContainer, onYagContainer;
  final Color su, suContainer, onSuContainer;

  static const light = BesinRenkleri(
    protein: Color(0xFFA33550),
    proteinContainer: Color(0xFFFFD9DF),
    onProteinContainer: Color(0xFF4A0B1C),
    karb: Color(0xFF865600),
    karbContainer: Color(0xFFFFDEA8),
    onKarbContainer: Color(0xFF2B1A00),
    yag: Color(0xFF566B1A),
    yagContainer: Color(0xFFD7EC9A),
    onYagContainer: Color(0xFF171F00),
    su: Color(0xFF1F5FA6),
    suContainer: Color(0xFFD3E4FF),
    onSuContainer: Color(0xFF001B3E),
  );

  static const dark = BesinRenkleri(
    protein: Color(0xFFFFB2BE),
    proteinContainer: Color(0xFF6B1B30),
    onProteinContainer: Color(0xFFFFD9DF),
    karb: Color(0xFFF2BE4B),
    karbContainer: Color(0xFF5C4000),
    onKarbContainer: Color(0xFFFFDEA8),
    yag: Color(0xFFB9CF6B),
    yagContainer: Color(0xFF3E4F00),
    onYagContainer: Color(0xFFD7EC9A),
    su: Color(0xFFA5CBFF),
    suContainer: Color(0xFF00468A),
    onSuContainer: Color(0xFFD3E4FF),
  );

  @override
  BesinRenkleri copyWith({
    Color? protein,
    Color? proteinContainer,
    Color? onProteinContainer,
    Color? karb,
    Color? karbContainer,
    Color? onKarbContainer,
    Color? yag,
    Color? yagContainer,
    Color? onYagContainer,
    Color? su,
    Color? suContainer,
    Color? onSuContainer,
  }) =>
      BesinRenkleri(
        protein: protein ?? this.protein,
        proteinContainer: proteinContainer ?? this.proteinContainer,
        onProteinContainer: onProteinContainer ?? this.onProteinContainer,
        karb: karb ?? this.karb,
        karbContainer: karbContainer ?? this.karbContainer,
        onKarbContainer: onKarbContainer ?? this.onKarbContainer,
        yag: yag ?? this.yag,
        yagContainer: yagContainer ?? this.yagContainer,
        onYagContainer: onYagContainer ?? this.onYagContainer,
        su: su ?? this.su,
        suContainer: suContainer ?? this.suContainer,
        onSuContainer: onSuContainer ?? this.onSuContainer,
      );

  @override
  BesinRenkleri lerp(ThemeExtension<BesinRenkleri>? other, double t) {
    if (other is! BesinRenkleri) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return BesinRenkleri(
      protein: l(protein, other.protein),
      proteinContainer: l(proteinContainer, other.proteinContainer),
      onProteinContainer: l(onProteinContainer, other.onProteinContainer),
      karb: l(karb, other.karb),
      karbContainer: l(karbContainer, other.karbContainer),
      onKarbContainer: l(onKarbContainer, other.onKarbContainer),
      yag: l(yag, other.yag),
      yagContainer: l(yagContainer, other.yagContainer),
      onYagContainer: l(onYagContainer, other.onYagContainer),
      su: l(su, other.su),
      suContainer: l(suContainer, other.suContainer),
      onSuContainer: l(onSuContainer, other.onSuContainer),
    );
  }
}

extension BesinRenkleriContext on BuildContext {
  BesinRenkleri get besin => Theme.of(this).extension<BesinRenkleri>()!;
}
