import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

int _runAudit(List<String> args) {
  final result =
      Process.runSync('python3', ['tools/audit_obtainable.py', ...args]);
  return result.exitCode;
}

void main() {
  test('auditoria estrita comprova 151/151 especies obteníveis', () {
    final tmp = File(
        '${Directory.systemTemp.createTempSync('gpmon').path}/obtencao.md');
    final code = _runAudit(['--out', tmp.path]);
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
      expect(row, isNot(contains('PENDENTE')), reason: row);
    }
    final mew = rows.last;
    expect(mew, contains('MEW'));
    expect(mew, contains('inalcançável no Red'));
    expect(rows.firstWhere((r) => r.contains('OMANYTE')), contains('fóssil:'));
    expect(rows.firstWhere((r) => r.contains('KABUTO |')), contains('fóssil:'));
    expect(
        rows.firstWhere((r) => r.contains('AERODACTYL')), contains('fóssil:'));
    expect(lines, contains(contains('Cobertura por tipo de obtenção')));
  });

  test('relatorio versionado existe, tem 151 linhas e nenhuma pendencia', () {
    final report = File('docs/evidencia/obtencao.md');
    expect(report.existsSync(), isTrue);
    final rows = report
        .readAsLinesSync()
        .where((l) => RegExp(r'^\|\s*\d{3}\s*\|').hasMatch(l))
        .toList();
    expect(rows, hasLength(151));
    for (final row in rows) {
      expect(row, isNot(contains('PENDENTE')), reason: row);
    }
  });
}
