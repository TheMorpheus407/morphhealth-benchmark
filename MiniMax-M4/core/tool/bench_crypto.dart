// Messung der Krypto-Grundfunktionen (Entwicklungshilfe, nicht Teil der App).
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:typed_data';

import 'package:morphhealth_core/src/crypto/crypto.dart';

Future<void> main() async {
  final service = CryptoService();
  final key = service.newDataKey();

  for (final size in [1024, 64 * 1024, 1024 * 1024]) {
    final data = Uint8List.fromList(List<int>.generate(size, (i) => i % 251));
    final sw = Stopwatch()..start();
    final sealed = await service.seal(key, data, aad: 'bench');
    final t1 = sw.elapsedMicroseconds;
    final clear = await service.open(key, sealed, aad: 'bench');
    final t2 = sw.elapsedMicroseconds;
    final ok = clear != null && clear.length == data.length;
    final kib = (size / 1024).toStringAsFixed(0).padLeft(5);
    final sealMs = (t1 / 1000).toStringAsFixed(2);
    final openMs = (t2 / 1000).toStringAsFixed(2);
    print('aes-gcm $kib KiB: seal $sealMs ms, open $openMs ms, ok=$ok');
  }

  const recordCount = 10000;
  final payloads = List<Uint8List>.generate(
    recordCount,
    (i) => Uint8List.fromList(utf8.encode(
        '{"k":"diary","v":{"id":"$i","food_name":"Haferflocken","quantity":123.45,'
        '"nutrients":{"energy_kcal":371.8,"protein":13.5,"carbohydrates":58.7,"fat":7.0}}}'.replaceAll('\\$i', '$i'))),
  );
  final sw = Stopwatch()..start();
  final sealedAll = <Uint8List>[];
  for (var i = 0; i < recordCount; i++) {
    sealedAll.add(await service.seal(key, payloads[i], aad: 'bench|$i'));
  }
  final sealMs = sw.elapsedMicroseconds / 1000;
  sw.reset();
  var opened = 0;
  for (var i = 0; i < recordCount; i++) {
    final clear = await service.open(key, sealedAll[i], aad: 'bench|$i');
    if (clear != null) opened++;
  }
  final openMs = sw.elapsedMicroseconds / 1000;
  print('records: $recordCount x ${payloads.first.length} B -> '
      'seal ${sealMs.toStringAsFixed(1)} ms, open ${openMs.toStringAsFixed(1)} ms, opened=$opened');

  for (final iterations in [100000, 210000, 600000]) {
    final sw2 = Stopwatch()..start();
    final derived = service.deriveKey(
      passphrase: utf8.encode('korrektes-pferd-batterie'),
      salt: Uint8List.fromList(List<int>.generate(16, (i) => i)),
      iterations: iterations,
    );
    final ms = sw2.elapsedMilliseconds;
    print('pbkdf2 $iterations: $ms ms (${derived.length} B)');
  }
}
