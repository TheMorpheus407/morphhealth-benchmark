import 'package:flutter/material.dart';

import 'l10n.dart';

/// Übersetzt die App-Texte; liest die Sprache aus dem lokalen Settings-Objekt.
class L10nTheme extends ThemeExtension<L10nTheme> {
  final L10n l10n;

  L10nTheme(this.l10n);

  @override
  ThemeExtension<L10nTheme> copyWith({L10n? l10n}) => L10nTheme(l10n ?? this.l10n);

  @override
  ThemeExtension<L10nTheme> lerp(ThemeExtension<L10nTheme>? other, double t) => this;
}

extension L10nExt on BuildContext {
  L10nTheme get l10nTheme => Theme.of(this).extension<L10nTheme>()!;
  L10n get l10n => l10nTheme.l10n;
  String t(String key) => l10n.t(key);
}
