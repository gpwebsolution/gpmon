import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _manifest() =>
    jsonDecode(File('assets/images/pokemon/manifest.json').readAsStringSync())
        as Map<String, dynamic>;

(int, int) _pngSize(File file) {
  final bytes = file.readAsBytesSync();
  expect(bytes.length, greaterThan(24), reason: file.path);
  expect(bytes.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
  int u32(int offset) =>
      (bytes[offset] << 24) |
      (bytes[offset + 1] << 16) |
      (bytes[offset + 2] << 8) |
      bytes[offset + 3];
  return (u32(16), u32(20));
}

void main() {
  test('151 sprites de Pokémon com manifesto e tamanhos corretos', () {
    final doc = _manifest();
    final meta = doc['meta'] as Map<String, dynamic>;
    expect(meta['count'], 151);
    expect(meta['frontSize'], 56);
    expect(meta['backSize'], 32);

    final pokemon = (doc['pokemon'] as List).cast<Map<String, dynamic>>();
    expect(pokemon, hasLength(151));
    expect(pokemon.map((p) => p['dex']).toSet(), hasLength(151));
    expect(pokemon.map((p) => p['key']).toSet(), hasLength(151));

    for (final entry in pokemon) {
      final front = File(entry['front'] as String);
      final back = File(entry['back'] as String);
      expect(front.existsSync(), isTrue, reason: front.path);
      expect(back.existsSync(), isTrue, reason: back.path);
      expect(_pngSize(front), (56, 56), reason: front.path);
      expect(_pngSize(back), (32, 32), reason: back.path);
      expect(entry['frontPlaceholder'], isTrue);
      expect(entry['backPlaceholder'], isTrue);
    }
  });
}
