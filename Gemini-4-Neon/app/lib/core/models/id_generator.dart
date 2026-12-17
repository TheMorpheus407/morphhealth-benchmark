import 'dart:math';

/// Generates compact, collision-resistant random identifiers using Dart's CSPRNG.
class IdGenerator {
  static final Random _secureRandom = Random.secure();
  static const String _hex = '0123456789abcdef';

  static String nextId([String prefix = 'id']) {
    final buf = StringBuffer(prefix)..write('_');
    for (var i = 0; i < 20; i++) {
      buf.write(_hex[_secureRandom.nextInt(16)]);
    }
    return buf.toString();
  }
}
