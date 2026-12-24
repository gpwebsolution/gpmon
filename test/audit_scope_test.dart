import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('auditoria de escopo Red-only passa sem ocorrencias proibidas', () {
    final tmp = File(
      '${Directory.systemTemp.createTempSync('gpmon_escopo').path}/escopo.md',
    );
    final result =
        Process.runSync('python3', ['tools/audit_scope.py', '--out', tmp.path]);
    expect(result.exitCode, 0, reason: '${result.stderr}${result.stdout}');
    final report = tmp.readAsStringSync();
    expect(report, contains('Resultado: **OK**'));
    expect(report, contains('Ocorrências proibidas no runtime: **0**'));
    expect(report, contains('Nenhuma ocorrência fora do escopo.'));
    expect(report, isNot(contains('**FALHA**')));
  });

  test('relatorio versionado de escopo e deterministico e atualizado', () {
    final tmp = File(
      '${Directory.systemTemp.createTempSync('gpmon_escopo').path}/escopo.md',
    );
    final result =
        Process.runSync('python3', ['tools/audit_scope.py', '--out', tmp.path]);
    expect(result.exitCode, 0, reason: '${result.stderr}${result.stdout}');
    final versioned = File('docs/evidencia/escopo.md');
    expect(versioned.existsSync(), isTrue);
    expect(tmp.readAsStringSync(), versioned.readAsStringSync());
  });
}
