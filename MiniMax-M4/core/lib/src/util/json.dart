/// Typisierte, fehlertolerante JSON-Zugriffe.
library;

/// Liest einen String oder `null`. Zahlen und Wahrheitswerte werden nicht
/// stillschweigend umgewandelt.
String? readString(Object? value) => value is String ? value : null;

/// Liest eine Zahl als `double`. Akzeptiert `num` sowie Zeichenketten mit
/// Dezimalpunkt (Open Food Facts liefert Werte gelegentlich als Text).
double? readDouble(Object? value) {
  if (value is num) {
    final d = value.toDouble();
    return d.isFinite ? d : null;
  }
  if (value is String) {
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    return parsed != null && parsed.isFinite ? parsed : null;
  }
  return null;
}

/// Liest eine ganze Zahl. Akzeptiert `int`, `double` mit integralem Wert und
/// Zeichenketten.
int? readInt(Object? value) {
  if (value is int) return value;
  if (value is double) return value == value.roundToDouble() ? value.toInt() : null;
  if (value is String) return int.tryParse(value.trim());
  return null;
}

/// Liest einen Wahrheitswert. Akzeptiert zusätzlich `"true"`/`"false"` und 0/1.
bool? readBool(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  if (value is String) {
    final v = value.trim().toLowerCase();
    if (v == 'true' || v == '1') return true;
    if (v == 'false' || v == '0') return false;
  }
  return null;
}

/// Liest eine Objekt-Map.
Map<String, Object?>? readMap(Object? value) {
  if (value is Map) {
    return value.map((key, v) => MapEntry(key.toString(), v));
  }
  return null;
}

/// Liest eine Liste.
List<Object?>? readList(Object? value) => value is List ? value : null;

/// Rundet auf [decimals] Nachkommastellen und beseitigt `-0.0`.
double roundTo(double value, int decimals) {
  if (!value.isFinite) return 0;
  final factor = _pow10(decimals);
  final rounded = (value * factor).roundToDouble() / factor;
  return rounded == 0 ? 0 : rounded;
}

double _pow10(int decimals) {
  var result = 1.0;
  for (var i = 0; i < decimals; i++) {
    result *= 10;
  }
  return result;
}
