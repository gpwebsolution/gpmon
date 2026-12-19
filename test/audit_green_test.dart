import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('auditoria de verde passa e classifica todos os assets DMG-only', () {
    final tmp = File(
      '${Directory.systemTemp.createTempSync('gpmon_audit').path}/audit.md',
    );
    final result =
        Process.runSync('python3', ['tools/audit_green.py', '--out', tmp.path]);
    expect(result.exitCode, 0, reason: '${result.stderr}${result.stdout}');
    final report = tmp.readAsStringSync();
    expect(report, contains('25 mapas'));
    expect(report, contains('558 PNGs DMG-only'));
    expect(report, contains('557 recoloridos em runtime'));
    expect(report, contains('`pokemon` | 453'));
    expect(report, contains('`trainers` | 47'));
    expect(report, contains('`ui` | 35'));
    expect(report, contains('`overworld` | 20'));
    expect(report, contains('`fx_anim` | 2'));
    expect(report, contains('assets/images/tilesets/gen1_dmg.png'));
    expect(report, contains('fase2_raros.png'));
    expect(report, contains('town_map_cor.png'));
    expect(report, contains('nenhum `Image.asset` de sprite sem paleta'));
    expect(report, isNot(contains('| FALHA |')));
  });

  test('relatorio versionado da Fase 6 é determinístico e atualizado', () {
    final tmp = File(
      '${Directory.systemTemp.createTempSync('gpmon_audit').path}/audit.md',
    );
    final result =
        Process.runSync('python3', ['tools/audit_green.py', '--out', tmp.path]);
    expect(result.exitCode, 0, reason: '${result.stderr}${result.stdout}');
    final versioned = File('docs/evidencia/audit_green.md');
    expect(versioned.existsSync(), isTrue);
    expect(tmp.readAsStringSync(), versioned.readAsStringSync());
  });
}
