#!/usr/bin/env dart
/// Lokaler Wartungszugang von MorphHealth (siehe SPEC.md, P10).
///
/// Läuft als eigener Linux-Prozess, ist nicht öffentlich erreichbar und
/// arbeitet auf demselben Datenformat und derselben Fachlogik wie die App.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:morphhealth_core/morphhealth_core.dart';
import 'package:path/path.dart' as p;

/// Ursprung der Lebensmittel-API, sofern er beim Bauen gesetzt wurde.
/// Ohne diesen Wert und ohne `--food-base-url` bleibt der Zugang offline.
const String _compiledFoodBaseUrl =
    String.fromEnvironment('MH_FOOD_BASE_URL', defaultValue: '');

/// User-Agent, sofern er beim Bauen gesetzt wurde.
const String _compiledFoodUserAgent =
    String.fromEnvironment('MH_FOOD_USER_AGENT', defaultValue: '');

/// Anzahl der Bytes des Datenschlüssels.
const int _keyLength = 32;

Future<void> main(List<String> args) async {
  final MhOptions options;
  try {
    options = _parseArgs(args);
  } on MorphHealthException catch (error) {
    _fail(error.message, exitCode: 2);
  }

  if (options.showHelp) {
    stderr.write(mhUsage);
    exit(0);
  }

  final dataDir = Directory(options.dataDir);
  final keyFile = File(options.keyFile);

  if (!p.isAbsolute(options.dataDir)) {
    _fail('--data-dir muss ein absoluter Pfad sein.', exitCode: 2);
  }
  if (!p.isAbsolute(options.keyFile)) {
    _fail('--key-file muss ein absoluter Pfad sein.', exitCode: 2);
  }
  if (p.equals(p.normalize(options.dataDir), p.normalize(options.keyFile)) ||
      p.isWithin(p.normalize(options.dataDir), p.normalize(options.keyFile))) {
    _fail(
      'Die Schlüsseldatei muss außerhalb des Datenverzeichnisses liegen.',
      exitCode: 2,
    );
  }

  final Uint8List key;
  try {
    key = await _readKey(keyFile);
  } on MorphHealthException catch (error) {
    _fail(error.message, exitCode: 2);
  }

  Clock clock = const SystemClock();
  if (options.now != null) {
    final parsed = tryParseInstant(options.now!);
    if (parsed == null) {
      _fail(
        '--now muss ein RFC3339-Zeitstempel sein (erhalten: "${options.now}").',
        exitCode: 2,
      );
    }
    clock = FixedClock(parsed.toLocal());
  }

  final baseUrl = (options.foodBaseUrl ?? _compiledFoodBaseUrl).trim();
  final userAgent = (options.foodUserAgent ?? _compiledFoodUserAgent).trim();

  MorphHealth app;
  try {
    final client = MhCli.buildFoodClient(
      baseUrl: baseUrl.isEmpty ? null : baseUrl,
      userAgent: userAgent.isEmpty ? null : userAgent,
      locale: 'de',
    );
    app = await MorphHealth.open(
      dataDir: dataDir,
      key: key,
      clock: clock,
      foodClient: client,
    );
  } on MorphHealthException catch (error) {
    _fail('${error.code}: ${error.message}', exitCode: 3);
  } on FileSystemException catch (error) {
    _fail('Dateisystemfehler: ${error.message}', exitCode: 3);
  }

  // Die Sprache der Lebensmittel-API folgt den Einstellungen des Bestands.
  final locale = app.settings.settings.locale;
  if (app.foodClient != null && app.foodClient!.locale != locale) {
    await app.close();
    final client = MhCli.buildFoodClient(
      baseUrl: baseUrl.isEmpty ? null : baseUrl,
      userAgent: userAgent.isEmpty ? null : userAgent,
      locale: locale,
    );
    app = await MorphHealth.open(
      dataDir: dataDir,
      key: key,
      clock: clock,
      foodClient: client,
    );
  }

  final cli = MhCli(
    app: app,
    foodBaseUrl: baseUrl.isEmpty ? null : baseUrl,
    foodUserAgent: userAgent.isEmpty ? null : userAgent,
  );

  final lines = stdin
      .transform(utf8.decoder)
      .transform(const LineSplitter());
  try {
    await for (final line in lines) {
      final response = await cli.handleLine(line);
      if (response == null) continue;
      stdout.writeln(jsonEncode(response));
      await stdout.flush();
    }
  } finally {
    await app.close();
  }
  exit(0);
}

MhOptions _parseArgs(List<String> args) {
  final values = <String, String>{};
  var showHelp = false;
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--help' || arg == '-h') {
      showHelp = true;
      continue;
    }
    if (!arg.startsWith('--')) {
      throw MorphHealthException(
        ErrorCodes.usageError,
        'Unerwartetes Argument "$arg".',
      );
    }
    final withoutPrefix = arg.substring(2);
    final separator = withoutPrefix.indexOf('=');
    if (separator >= 0) {
      values[withoutPrefix.substring(0, separator)] =
          withoutPrefix.substring(separator + 1);
      continue;
    }
    if (i + 1 >= args.length) {
      throw MorphHealthException(
        ErrorCodes.usageError,
        'Für "$arg" fehlt ein Wert.',
      );
    }
    values[withoutPrefix] = args[++i];
  }

  const allowed = <String>{
    'data-dir',
    'key-file',
    'now',
    'food-base-url',
    'food-user-agent',
  };
  for (final key in values.keys) {
    if (!allowed.contains(key)) {
      throw MorphHealthException(
        ErrorCodes.usageError,
        'Unbekannte Option "--$key".',
      );
    }
  }

  // Die Hilfe lässt sich ohne die Pflichtoptionen anzeigen.
  if (showHelp) {
    return const MhOptions(dataDir: '', keyFile: '', showHelp: true);
  }

  final dataDir = values['data-dir'];
  final keyFile = values['key-file'];
  if (dataDir == null || dataDir.isEmpty) {
    throw MorphHealthException(
      ErrorCodes.usageError,
      'Die Option --data-dir ist erforderlich.',
    );
  }
  if (keyFile == null || keyFile.isEmpty) {
    throw MorphHealthException(
      ErrorCodes.usageError,
      'Die Option --key-file ist erforderlich.',
    );
  }

  return MhOptions(
    dataDir: dataDir,
    keyFile: keyFile,
    now: values['now'],
    foodBaseUrl: values['food-base-url'],
    foodUserAgent: values['food-user-agent'],
    showHelp: showHelp,
  );
}

Future<Uint8List> _readKey(File file) async {
  if (!await file.exists()) {
    throw MorphHealthException(
      ErrorCodes.usageError,
      'Die Schlüsseldatei "${file.path}" existiert nicht.',
    );
  }
  final bytes = await file.readAsBytes();
  if (bytes.length == _keyLength) {
    return Uint8List.fromList(bytes);
  }
  // Ein abschließender Zeilenumbruch wird toleriert.
  var end = bytes.length;
  while (end > 0 &&
      (bytes[end - 1] == 0x0a || bytes[end - 1] == 0x0d || bytes[end - 1] == 0x20)) {
    end--;
  }
  if (end == _keyLength) {
    return Uint8List.fromList(bytes.sublist(0, end));
  }
  final looksHex = RegExp(r'^[0-9a-fA-F]{64}$')
      .hasMatch(String.fromCharCodes(bytes.sublist(0, end < 64 ? end : 64)));
  throw MorphHealthException(
    ErrorCodes.usageError,
    'Die Schlüsseldatei muss genau $_keyLength rohe Bytes enthalten '
        '(erhalten: ${bytes.length} Byte).'
        '${looksHex ? ' Die Datei sieht wie eine Hexadezimaldarstellung aus; '
            'erwartet werden rohe Bytes, z. B. aus "head -c 32 /dev/urandom".' : ''}',
  );
}

Never _fail(String message, {required int exitCode}) {
  stderr.writeln('mh: $message');
  stderr.writeln(mhUsage);
  exit(exitCode);
}
