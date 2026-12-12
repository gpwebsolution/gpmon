import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _requiredDocs = <String>[
  'README.md',
  'CHANGELOG.md',
  'docs/STATUS.md',
  'docs/PLANO.md',
  'docs/ARQUITETURA.md',
  'docs/REGRAS_GEN1.md',
  'docs/DADOS.md',
  'docs/MAPAS.md',
  'docs/ARTE.md',
  'docs/AUDIO.md',
  'docs/TESTES.md',
  'docs/RELEASE_ANDROID.md',
  'docs/GLOSSARIO.md',
  'docs/FONTES.md',
  'docs/DECISOES.md',
  'docs/BUGS_ORIGINAIS.md',
  'docs/PENDENCIAS.md',
];

final _linkPattern = RegExp(r'\[[^\]]*\]\(([^)]+)\)');

Iterable<String> _relativeTargets(String content) sync* {
  for (final match in _linkPattern.allMatches(content)) {
    final target = match.group(1)!.trim();
    if (target.startsWith('http://') ||
        target.startsWith('https://') ||
        target.startsWith('mailto:') ||
        target.startsWith('#')) {
      continue;
    }
    final withoutAnchor = target.split('#').first;
    if (withoutAnchor.isEmpty) continue;
    yield withoutAnchor;
  }
}

void main() {
  test('documentos obrigatórios existem e não estão vazios', () {
    for (final path in _requiredDocs) {
      final file = File(path);
      expect(file.existsSync(), isTrue, reason: 'faltando: $path');
      expect(file.readAsStringSync().trim().isNotEmpty, isTrue,
          reason: 'vazio: $path');
    }
  });

  test('documentos têm data de atualização', () {
    for (final path in _requiredDocs.where((p) => p.startsWith('docs/'))) {
      final content = File(path).readAsStringSync();
      expect(content.contains('Atualizado em'), isTrue,
          reason: 'sem "Atualizado em": $path');
    }
  });

  test('links relativos da documentação resolvem', () {
    final missing = <String>[];
    for (final path in _requiredDocs) {
      final file = File(path);
      final dir = file.parent;
      for (final target in _relativeTargets(file.readAsStringSync())) {
        final resolved = File(
          target.startsWith('/') ? target : '${dir.path}/$target',
        );
        if (!resolved.existsSync() && !Directory(resolved.path).existsSync()) {
          missing.add('$path -> $target');
        }
      }
    }
    expect(missing, isEmpty, reason: 'links quebrados:\n${missing.join('\n')}');
  });

  test('README aponta para todos os documentos de docs/', () {
    final readme = File('README.md').readAsStringSync();
    for (final path in _requiredDocs.where((p) => p.startsWith('docs/'))) {
      final name = path.substring('docs/'.length);
      expect(readme.contains('docs/$name'), isTrue,
          reason: 'README não cita $path');
    }
  });
}
