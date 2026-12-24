/// Portão de cobertura para as áreas críticas do jogo.
///
/// Uso: `flutter test --coverage` e depois
/// `dart run tools/check_coverage.dart [coverage/lcov.info]`.
library;

import 'dart:io';

const _thresholds = <String, double>{
  'lib/game/battle.dart': 90,
  'lib/game/models.dart': 85,
  'lib/game/data/models.dart': 55,
  'lib/game/save_storage.dart': 80,
  'lib/game/script/script_engine.dart': 85,
};

class _FileCoverage {
  _FileCoverage(this.path);
  final String path;
  int lines = 0;
  int hit = 0;
  double get percent => lines == 0 ? 0 : 100 * hit / lines;
}

Map<String, _FileCoverage> _parse(String raw) {
  final out = <String, _FileCoverage>{};
  _FileCoverage? current;
  for (final line in raw.split('\n')) {
    if (line.startsWith('SF:')) {
      current = _FileCoverage(line.substring(3).trim());
      out[current.path] = current;
    } else if (current != null && line.startsWith('LF:')) {
      current.lines = int.tryParse(line.substring(3).trim()) ?? 0;
    } else if (current != null && line.startsWith('LH:')) {
      current.hit = int.tryParse(line.substring(3).trim()) ?? 0;
    }
  }
  return out;
}

void main(List<String> args) {
  final path = args.isNotEmpty ? args.first : 'coverage/lcov.info';
  final file = File(path);
  if (!file.existsSync()) {
    stderr.writeln('Cobertura não encontrada em $path. '
        'Rode `flutter test --coverage` antes.');
    exit(2);
  }

  final coverage = _parse(file.readAsStringSync());
  var failed = false;
  for (final entry in _thresholds.entries) {
    final found = coverage.values.where((c) => c.path.endsWith(entry.key));
    if (found.isEmpty) {
      stderr.writeln('FALTANDO ${entry.key} (sem dados no lcov)');
      failed = true;
      continue;
    }
    final value = found.first;
    final ok = value.percent >= entry.value;
    final status = ok ? 'ok  ' : 'BAIXO';
    stdout.writeln('$status ${value.percent.toStringAsFixed(1).padLeft(5)}%'
        ' (mín ${entry.value.toStringAsFixed(0)}%)  ${entry.key}');
    if (!ok) failed = true;
  }

  if (failed) {
    stderr.writeln('\nCobertura abaixo do mínimo.');
    exit(1);
  }
  stdout.writeln('\nCobertura dentro do mínimo.');
}
