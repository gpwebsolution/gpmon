import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

int _runAudit(List<String> args) {
  final result =
      Process.runSync('python3', ['tools/audit_obtainable.py', ...args]);
  return result.exitCode;
}

void main() {
  test('obtencao.md lista as 151 especies com fonte ou pendencia documentada',
      () {
    final tmp = File(
        '${Directory.systemTemp.createTempSync('gpmon').path}/obtencao.md');
    final code = _runAudit(['--allow-pending', '--out', tmp.path]);
    expect(code, 0);
    expect(tmp.existsSync(), isTrue);
    final lines = tmp.readAsLinesSync();
    final rows =
        lines.where((l) => RegExp(r'^\|\s*\d{3}\s*\|').hasMatch(l)).toList();
    expect(rows, hasLength(151));
    for (final row in rows) {
      final cols = row.split('|');
      expect(cols.length, greaterThanOrEqualTo(5), reason: row);
      expect(cols[3].trim(), isNotEmpty, reason: row);
    }
  });

  test('relatorio versionado existe e tem 151 linhas de especies', () {
    final report = File('docs/evidencia/obtencao.md');
    expect(report.existsSync(), isTrue);
    final rows = report
        .readAsLinesSync()
        .where((l) => RegExp(r'^\|\s*\d{3}\s*\|').hasMatch(l))
        .toList();
    expect(rows, hasLength(151));
  });
}
