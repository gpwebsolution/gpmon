import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/crash_log.dart';

void main() {
  late Directory dir;

  setUp(() {
    CrashLog.reset();
    dir = Directory.systemTemp.createTempSync('gpmon_note_');
    CrashLog.overrideDir = dir;
  });

  tearDown(() {
    CrashLog.reset();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('note grava com prefixo AVISO e não como crash', () async {
    await CrashLog.note('diálogo vazio', at: DateTime.utc(2026));
    final content = await CrashLog.read();
    expect(content, contains('[AVISO]'));
    expect(content, contains('diálogo vazio'));
    expect(content, isNot(contains('GPMON crash')));
  });

  test('avisos idênticos em menos de 2s são agrupados', () async {
    final t0 = DateTime.utc(2026, 1, 1, 0, 0, 0);
    expect(await CrashLog.note('mesmo aviso', at: t0), isNotNull);
    expect(
        await CrashLog.note('mesmo aviso',
            at: t0.add(const Duration(milliseconds: 500))),
        isNull);
    expect(
        await CrashLog.note('outro aviso',
            at: t0.add(const Duration(seconds: 3))),
        isNotNull);
    final content = await CrashLog.read();
    expect(content, contains('1 aviso(s) idêntico(s) suprimido(s)'));
  });

  test('rotação guarda o excesso em crash.old.log', () async {
    await CrashLog.record('x' * (CrashLog.maxBytes + 4096), null);
    expect(File('${dir.path}/crash.old.log').existsSync(), isTrue);
    final content = await CrashLog.read();
    expect(content!.length, lessThanOrEqualTo(CrashLog.maxBytes));
  });
}
