import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/crash_log.dart';
import 'package:gpmon/main.dart';

void main() {
  late Directory dir;

  setUp(() {
    CrashLog.reset();
    dir = Directory.systemTemp.createTempSync('gpmon_crash_');
    CrashLog.overrideDir = dir;
  });

  tearDown(() {
    CrashLog.reset();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('format inclui timestamp, erro e stack', () {
    final s = CrashLog.format(
      StateError('boom'),
      StackTrace.fromString('#0 origem'),
      at: DateTime.utc(2026, 1, 2, 3, 4, 5),
    );
    expect(s, contains('2026-01-02T03:04:05.000Z'));
    expect(s, contains('Bad state: boom'));
    expect(s, contains('#0 origem'));
  });

  test('record grava, acumula e read devolve', () async {
    final file =
        await CrashLog.record('primeiro', null, at: DateTime.utc(2026));
    expect(file, isNotNull);
    await CrashLog.record(
      'segundo',
      StackTrace.fromString('#1 fim'),
      at: DateTime.utc(2026),
    );

    final content = await CrashLog.read();
    expect(content, contains('primeiro'));
    expect(content, contains('segundo'));
    expect(File('${dir.path}/crash.log').existsSync(), isTrue);
  });

  test('record mantém só o fim quando passa de 64 KB', () async {
    await CrashLog.record('x' * (70 * 1024), null);
    await CrashLog.record('FIM-DO-LOG', null);

    final content = (await CrashLog.read())!;
    expect(content.length, lessThanOrEqualTo(CrashLog.maxBytes));
    expect(content, contains('FIM-DO-LOG'));
  });

  test('read sem arquivo devolve null', () async {
    expect(await CrashLog.read(), isNull);
  });

  test('installCrashHandlers registra FlutterError no crash.log', () async {
    final previous = FlutterError.onError;
    try {
      FlutterError.onError = (_) {};
      installCrashHandlers();
      FlutterError.reportError(
        FlutterErrorDetails(exception: StateError('falha-widget')),
      );
      for (var i = 0; i < 50; i++) {
        final text = await CrashLog.read();
        if (text != null && text.contains('falha-widget')) break;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    } finally {
      FlutterError.onError = previous;
    }

    expect(await CrashLog.read(), contains('falha-widget'));
  });
}
