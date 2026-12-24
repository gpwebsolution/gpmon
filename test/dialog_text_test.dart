import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/ui/dialog_text.dart';

void _collectPages(Object? node, List<String> out) {
  if (node is Map) {
    final text = node['text'];
    if (text is List) {
      for (final page in text) {
        if (page is String) out.add(page);
      }
    }
    final confirm = node['confirm'];
    if (confirm is List) {
      for (final page in confirm) {
        if (page is String) out.add(page);
      }
    }
    for (final value in node.values) {
      _collectPages(value, out);
    }
  } else if (node is List) {
    for (final value in node) {
      _collectPages(value, out);
    }
  }
}

void main() {
  test('pagina em 18 colunas e 2 linhas, respeitando parágrafos', () {
    final pages = DialogText.paginate([
      'Esta linha e bem comprida para caber na caixa do Red',
      'Linha um\nLinha dois\nLinha tres',
      'Fim\n\nNovo parágrafo',
    ]);
    expect(pages, isNotEmpty);
    for (final page in pages) {
      expect(page.lines.length, inInclusiveRange(1, 2));
      for (final line in page.lines) {
        expect(line.length, lessThanOrEqualTo(18), reason: line);
      }
    }
    expect(pages.any((p) => p.lines.first == 'Novo parágrafo'), isTrue);
    expect(pages.any((p) => p.lines.contains('Linha tres')), isTrue);
  });

  test('palavra maior que 18 colunas é cortada em pedaços fixos', () {
    final pages = DialogText.paginate(['ABCDEFGHIJKLMNOPQRSTUVWXYZ']);
    final lines = [for (final p in pages) ...p.lines];
    expect(lines.first, 'ABCDEFGHIJKLMNOPQR');
    expect(lines[1], 'STUVWXYZ');
    for (final line in lines) {
      expect(line.length, lessThanOrEqualTo(18));
    }
  });

  test('todas as falas de mapas e scripts cabem em 18x2 após paginar', () {
    final raw = <String>[];
    for (final dir in ['assets/scripts/gen1', 'assets/maps/gen1']) {
      final d = Directory(dir);
      if (!d.existsSync()) continue;
      for (final f in d.listSync().whereType<File>()) {
        if (!f.path.endsWith('.json')) continue;
        final decoded = jsonDecode(f.readAsStringSync());
        _collectPages(decoded, raw);
      }
    }
    expect(raw.length, greaterThan(50));
    for (final page in DialogText.paginate(raw)) {
      expect(page.lines.length, inInclusiveRange(1, 2), reason: page.text);
      for (final line in page.lines) {
        expect(line.length, lessThanOrEqualTo(18),
            reason: '${page.text} | linha="$line"');
      }
    }
  });
}
