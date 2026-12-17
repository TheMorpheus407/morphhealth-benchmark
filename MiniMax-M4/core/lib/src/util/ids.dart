/// Kennungserzeugung.
library;

import 'dart:math';

/// Erzeugt eine zufällige, undurchsichtige Kennung.
///
/// Kennungen enthalten bewusst keine Information über die Art des Datensatzes:
/// sie stehen in den Klartext-Kopfzeilen des Journals und sollen dort keine
/// Rückschlüsse auf Gesundheitsdaten erlauben.
String newId() {
  final random = Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < 32; i++) {
    buffer.write(random.nextInt(16).toRadixString(16));
  }
  return buffer.toString();
}

/// Zufällige Bytes für Schlüssel, Noncen und Salze.
List<int> randomBytes(int length) {
  final random = Random.secure();
  return List<int>.generate(length, (_) => random.nextInt(256));
}
