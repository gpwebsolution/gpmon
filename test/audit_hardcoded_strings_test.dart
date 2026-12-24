import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('auditoria de strings fixas em lib passa sem termos v1', () {
    final tmp = File(
      '${Directory.systemTemp.createTempSync('gpmon_hardcoded').path}/strings.md',
    );
    final result = Process.runSync(
      'python3',
      ['tools/audit_hardcoded_strings.py', '--out', tmp.path],
    );
    expect(result.exitCode, 0, reason: '${result.stderr}${result.stdout}');
    final report = tmp.readAsStringSync();
    expect(report, contains('Resultado: **OK**'));
    expect(report, contains('Novos textos fixos fora da baseline: **0**'));
    expect(report, contains('Termos v1 proibidos: **0**'));
  });
}
