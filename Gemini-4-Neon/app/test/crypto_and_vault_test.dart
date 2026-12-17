import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/clock/clock.dart';
import 'package:morphhealth/core/crypto/vault_crypto.dart';
import 'package:morphhealth/core/models/hydration_entry.dart';
import 'package:morphhealth/core/models/local_date.dart';
import 'package:morphhealth/core/models/symptom_entry.dart';
import 'package:morphhealth/core/services/backup_service.dart';
import 'package:morphhealth/core/storage/encrypted_vault_store.dart';
import 'package:morphhealth/core/storage/health_repository.dart';
import 'package:path/path.dart' as p;

void main() {
  group('Encrypted vault & backup cryptography', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('mh_crypto_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('persists encrypted snapshot & WAL with zero plaintext and rejects wrong key', () async {
      final key = VaultCrypto.randomBytes(32);
      final wrongKey = VaultCrypto.randomBytes(32);
      final clock = OffsetAwareFixedClock.parse('2026-09-23T12:00:00+02:00');
      final dataDir = p.join(tempDir.path, 'vault1');

      final repo = await HealthRepository.open(
        dataDir: dataDir,
        masterKey: key,
        clock: clock,
      );
      final sample = BackupService.buildSampleDocument(LocalDate(2026, 9, 23));
      await repo.replaceWithDocument(sample);

      // Append an incremental WAL mutation
      await repo.upsertSymptom(
        SymptomEntry(
          id: 'sym_secret',
          name: 'MigräneSpezialTest',
          intensity: 7,
          localDate: LocalDate(2026, 9, 23),
          timestamp: '2026-09-23T13:00:00Z',
          note: 'GeheimeNotiz123',
        ),
      );

      final vaultBytes = await File(p.join(dataDir, 'vault.enc')).readAsBytes();
      final walBytes = await File(p.join(dataDir, 'wal.enc')).readAsBytes();
      expect(vaultBytes.sublist(0, 4), equals(EncryptedVaultStore.snapshotMagic));
      expect(walBytes.sublist(0, 4), equals(EncryptedVaultStore.walMagic));

      final combinedText = latin1.decode([...vaultBytes, ...walBytes]);
      expect(combinedText.contains('Haferflocken'), isFalse);
      expect(combinedText.contains('MigräneSpezialTest'), isFalse);
      expect(combinedText.contains('GeheimeNotiz123'), isFalse);
      expect(combinedText.contains('Kopfschmerzen'), isFalse);

      // Reopen with correct key preserves both snapshot and WAL mutation
      final reopened = await HealthRepository.open(
        dataDir: dataDir,
        masterKey: key,
        clock: clock,
      );
      expect(reopened.getSymptomById('sym_secret')?.name, 'MigräneSpezialTest');
      expect(reopened.allMeals.length, sample.mealEntries.length);

      // Reopen with wrong key must fail with authentication_failed
      await expectLater(
        () => HealthRepository.open(
          dataDir: dataDir,
          masterKey: wrongKey,
          clock: clock,
        ),
        throwsA(
          isA<VaultCryptoException>().having(
            (e) => e.code,
            'code',
            'authentication_failed',
          ),
        ),
      );

      // Tampering with ciphertext fails authentication
      final tampered = Uint8List.fromList(vaultBytes);
      tampered[tampered.length - 20] ^= 0x55;
      await File(p.join(dataDir, 'vault.enc')).writeAsBytes(tampered);
      await expectLater(
        () => HealthRepository.open(
          dataDir: dataDir,
          masterKey: key,
          clock: clock,
        ),
        throwsA(isA<VaultCryptoException>()),
      );
    });

    test('WAL auto-compacts after threshold and survives reopen cleanly', () async {
      final key = VaultCrypto.randomBytes(32);
      final clock = OffsetAwareFixedClock.parse('2026-09-23T12:00:00Z');
      final dataDir = p.join(tempDir.path, 'vault_compact');

      final repo = await HealthRepository.open(
        dataDir: dataDir,
        masterKey: key,
        clock: clock,
      );
      for (var i = 0; i < EncryptedVaultStore.autoCompactThreshold + 5; i++) {
        await repo.upsertWater(
          WaterEntry(
            id: 'w_$i',
            amountMl: 200,
            localDate: LocalDate(2026, 9, 23),
            timestamp: '2026-09-23T10:00:${(i % 60).toString().padLeft(2, '0')}Z',
          ),
        );
      }

      // Compaction should have occurred, resetting wal frame count to 5
      expect(repo.store.walFrameCount, 5);
      final reopened = await HealthRepository.open(
        dataDir: dataDir,
        masterKey: key,
        clock: clock,
      );
      expect(reopened.allWaters.length, EncryptedVaultStore.autoCompactThreshold + 5);
    });

    test('passphrase .mhbackup restores onto fresh installation with different master key', () async {
      final keyA = VaultCrypto.randomBytes(32);
      final keyB = VaultCrypto.randomBytes(32);
      final clock = OffsetAwareFixedClock.parse('2026-09-23T12:00:00Z');

      final repoA = await HealthRepository.open(
        dataDir: p.join(tempDir.path, 'install_a'),
        masterKey: keyA,
        clock: clock,
      );
      final sample = BackupService.buildSampleDocument(LocalDate(2026, 9, 23));
      await repoA.replaceWithDocument(sample);

      final backupSvcA = BackupService(repoA);
      final backupBytes = await backupSvcA.exportEncryptedBackupBytes(
        passphrase: 'correct-horse-battery-staple',
      );
      final backupStr = utf8.decode(backupBytes);
      expect(backupStr.contains('morphhealth.backup'), isTrue);
      expect(backupStr.contains('argon2id'), isTrue);
      expect(backupStr.contains('Haferflocken'), isFalse);

      // Fresh installation B with a completely different master key
      final repoB = await HealthRepository.open(
        dataDir: p.join(tempDir.path, 'install_b'),
        masterKey: keyB,
        clock: clock,
      );
      final backupSvcB = BackupService(repoB);

      // Wrong passphrase fails without mutating repoB
      await expectLater(
        () => backupSvcB.restoreEncryptedBackupBytes(
          bytes: backupBytes,
          passphrase: 'wrong-passphrase',
        ),
        throwsA(
          isA<VaultCryptoException>().having(
            (e) => e.code,
            'code',
            'authentication_failed',
          ),
        ),
      );
      expect(repoB.allMeals, isEmpty);

      // Tampering with AAD-protected KDF parameters fails authentication
      final tamperedMap = jsonDecode(backupStr) as Map<String, dynamic>;
      (tamperedMap['kdf'] as Map<String, dynamic>)['iterations'] = 2;
      final tamperedBytes = Uint8List.fromList(utf8.encode(jsonEncode(tamperedMap)));
      await expectLater(
        () => backupSvcB.restoreEncryptedBackupBytes(
          bytes: tamperedBytes,
          passphrase: 'correct-horse-battery-staple',
        ),
        throwsA(isA<VaultCryptoException>()),
      );

      // Valid restore succeeds completely
      final report = await backupSvcB.restoreEncryptedBackupBytes(
        bytes: backupBytes,
        passphrase: 'correct-horse-battery-staple',
      );
      expect(report.replaced, isTrue);
      expect(repoB.allMeals.length, sample.mealEntries.length);
      expect(repoB.allPeriods.length, sample.periodRecords.length);
      expect(repoB.allFoods.length, sample.foods.length);

      // Wipe clears all files and in-memory records
      final newKey = VaultCrypto.randomBytes(32);
      await repoB.wipeAll(newMasterKey: newKey);
      expect(repoB.totalDiaryEntryCount, 0);
      expect(await File(p.join(tempDir.path, 'install_b', 'vault.enc')).exists(), isFalse);
    });
  });
}
