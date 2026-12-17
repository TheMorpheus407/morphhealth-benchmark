import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/domain.dart';
import 'package:morphhealth/core/storage.dart';

void main() {
  test(
    'local store authenticates and atomically replaces its document',
    () async {
      final scratch = await Directory('.dart_tool').create(recursive: true);
      final directory = await scratch.createTemp('storage-test-');
      addTearDown(() => directory.delete(recursive: true));

      final key = Uint8List.fromList(List<int>.generate(32, (index) => index));
      final store = EncryptedStore(directory, key);
      final document = parseDocument(exampleDocument());
      expect(await store.read(), emptyDocument());
      await store.write(document);

      final file = File('${directory.path}/$storeFilename');
      final ciphertext = await file.readAsBytes();
      expect(ascii.decode(ciphertext.take(8).toList()), 'MHSTORE1');
      expect(
        utf8.decode(ciphertext, allowMalformed: true),
        isNot(contains('schemaVersion')),
      );
      expect(await EncryptedStore(directory, key).read(), document);

      final wrong = EncryptedStore(directory, Uint8List(32));
      await expectLater(wrong.read(), throwsA(isA<StorageException>()));
      await expectLater(
        wrong.write(emptyDocument()),
        throwsA(isA<StorageException>()),
      );
      expect(await file.readAsBytes(), ciphertext);

      await expectLater(
        store.write({'schemaVersion': 9}),
        throwsFormatException,
      );
      expect(await file.readAsBytes(), ciphertext);

      await store.write(emptyDocument());
      expect(await store.read(), emptyDocument());
      expect(await file.readAsBytes(), isNot(ciphertext));
    },
  );

  test('passphrase backup can be restored and detects tampering', () async {
    const passphrase = 'Gründlich prüfbare Sicherung 17';
    final document = parseDocument(exampleDocument());
    final backup = await encryptBackup(document, passphrase);
    expect(ascii.decode(backup.take(8).toList()), 'MHBACK01');
    expect(
      utf8.decode(backup, allowMalformed: true),
      isNot(contains('schemaVersion')),
    );
    expect(await decryptBackup(backup, passphrase), document);

    await expectLater(
      decryptBackup(backup, 'incorrect'),
      throwsA(
        isA<StorageException>().having(
          (error) => error.code,
          'code',
          'backup_authentication_failed',
        ),
      ),
    );
    backup[backup.length - 17] ^= 0x40;
    await expectLater(
      decryptBackup(backup, passphrase),
      throwsA(isA<StorageException>()),
    );
  });
}
