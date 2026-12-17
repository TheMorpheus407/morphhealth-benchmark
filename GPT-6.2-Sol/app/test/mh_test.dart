import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:morphhealth/core/domain.dart';

const _timeout = Duration(seconds: 12);

void main() {
  test(
    'mh serves JSON Lines and persists portable data across processes',
    () async {
      final scratch = await Directory('.dart_tool').create(recursive: true);
      final work = await scratch.createTemp('mh-contract-');
      addTearDown(() => work.delete(recursive: true));
      final key = File('${work.absolute.path}/key');
      await key.writeAsBytes(List<int>.generate(32, (index) => index));
      final executable = '${Directory.current.parent.path}/mh';
      final arguments = [
        '--data-dir',
        '${work.absolute.path}/data',
        '--key-file',
        key.path,
        '--now',
        '2026-10-01T00:15:01+02:00',
      ];

      final first = await _start(executable, arguments);
      // A response must arrive while stdin is still open, even on the first line.
      final description = _data(await first.request('describe'));
      expect(description['clock'], {
        'now': '2026-10-01T00:15:01+02:00',
        'today': '2026-10-01',
      });
      final document = description['exampleDocument'] as Json;
      final imported = _data(
        await first.request('portable.import', {
          'document': document,
          'confirm_replace': true,
        }),
      );
      expect(imported['replaced'], isTrue);
      expect((imported['counts'] as Json)['entries'], 1);

      final unacknowledged = await first.request('portable.export');
      expect(unacknowledged['ok'], isFalse);
      expect(unacknowledged, isNot(contains('data')));
      expect(
        (unacknowledged['error'] as Json)['code'],
        'confirmation_required',
      );
      await first.finish();

      final restarted = await _start(executable, arguments);
      expect(
        _data(
          await restarted.request('portable.export', {'ack_plaintext': true}),
        ),
        document,
      );
      final day = _data(
        await restarted.request('nutrition.day', {'date': '2026-09-20'}),
      );
      expect(day['waterMl'], 250);
      expect(day['loggedCaffeineMg'], 80);
      expect((day['totals'] as Json)['kcal'], 222);

      final forecast = _data(
        await restarted.request('cycle.forecast', {'on': '2026-10-01'}),
      );
      expect(forecast['status'], 'estimate');
      expect(forecast['sampleCount'], 2);
      expect(forecast['start'], '2026-10-19');
      await restarted.finish();
    },
    skip: !Platform.isLinux,
  );
}

Json _data(Json response) {
  expect(response['ok'], isTrue, reason: '${response['error']}');
  return response['data'] as Json;
}

Future<_Cli> _start(String executable, List<String> arguments) async {
  final cli = _Cli(await Process.start(executable, arguments));
  addTearDown(cli.dispose);
  return cli;
}

class _Cli {
  _Cli(this.process)
    : lines = StreamIterator(
        process.stdout.transform(utf8.decoder).transform(const LineSplitter()),
      ),
      errors = process.stderr.transform(utf8.decoder).join();

  final Process process;
  final StreamIterator<String> lines;
  final Future<String> errors;
  int nextRequest = 1;

  Future<Json> request(String op, [Json fields = const {}]) async {
    final id = nextRequest++;
    process.stdin.writeln(jsonEncode({'request_id': id, 'op': op, ...fields}));
    await process.stdin.flush().timeout(_timeout);
    expect(await lines.moveNext().timeout(_timeout), isTrue);
    final response = jsonDecode(lines.current) as Json;
    expect(response['request_id'], id);
    return response;
  }

  Future<void> finish() async {
    await process.stdin.close().timeout(_timeout);
    expect(await lines.moveNext().timeout(_timeout), isFalse);
    final exit = await process.exitCode.timeout(_timeout);
    expect(exit, 0, reason: await errors.timeout(_timeout));
  }

  Future<void> dispose() async {
    process.kill();
    await lines.cancel();
    await process.exitCode.timeout(_timeout);
  }
}
