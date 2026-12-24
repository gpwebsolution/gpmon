import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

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

Future<Set<int>> _opaqueTones(File file) async {
  final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
  final frame = await codec.getNextFrame();
  final data = await frame.image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final bytes = data!.buffer.asUint8List();
  final tones = <int>{};
  for (var i = 0; i + 3 < bytes.length; i += 4) {
    if (bytes[i + 3] == 0) continue;
    expect(bytes[i + 3], 255, reason: 'alpha parcial em ${file.path}');
    tones.add((bytes[i] << 16) | (bytes[i + 1] << 8) | bytes[i + 2]);
  }
  frame.image.dispose();
  codec.dispose();
  return tones;
}

Future<List<int>> _cornerAlphas(File file) async {
  final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final bytes = data!.buffer.asUint8List();
  final width = image.width;
  final height = image.height;
  int alphaAt(int x, int y) => bytes[(y * width + x) * 4 + 3];
  final corners = [
    alphaAt(0, 0),
    alphaAt(width - 1, 0),
    alphaAt(0, height - 1),
    alphaAt(width - 1, height - 1),
  ];
  image.dispose();
  codec.dispose();
  return corners;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('151 sprites nativos do Red com manifesto e tamanhos corretos', () {
    final doc = _manifest();
    final meta = doc['meta'] as Map<String, dynamic>;
    expect(meta['count'], 151);
    expect(meta['frontSize'], 56);
    expect(meta['backSize'], 32);
    expect(meta['iconSize'], 16);
    expect(meta['source'], 'pret/pokered');
    expect((meta['pokeredCommit'] as String).length, 40);

    final pokemon = (doc['pokemon'] as List).cast<Map<String, dynamic>>();
    expect(pokemon, hasLength(151));
    expect(pokemon.map((p) => p['dex']).toSet(), hasLength(151));
    expect(pokemon.map((p) => p['key']).toSet(), hasLength(151));

    for (final entry in pokemon) {
      final front = File(entry['front'] as String);
      final back = File(entry['back'] as String);
      final icon = File(entry['icon'] as String);
      expect(front.existsSync(), isTrue, reason: front.path);
      expect(back.existsSync(), isTrue, reason: back.path);
      expect(icon.existsSync(), isTrue, reason: icon.path);
      expect(_pngSize(front), (56, 56), reason: front.path);
      expect(_pngSize(back), (32, 32), reason: back.path);
      expect(_pngSize(icon), (16, 16), reason: icon.path);
      expect(entry['frontPlaceholder'], isFalse);
      expect(entry['backPlaceholder'], isFalse);
      expect(entry['source'] as String, startsWith('pret/pokered@'));
      expect(entry['iconSource'] as String, startsWith('pret/pokered@'));
      expect(entry['iconShape'], isA<String>());
    }
  });

  test('sprites têm 4 tons opacos no máximo e fundo transparente', () async {
    final doc = _manifest();
    final pokemon = (doc['pokemon'] as List).cast<Map<String, dynamic>>();
    for (final entry in pokemon) {
      for (final key in ['front', 'back', 'icon']) {
        final file = File(entry[key] as String);
        final tones = await _opaqueTones(file);
        expect(tones.length, lessThanOrEqualTo(4), reason: file.path);
        expect(tones.length, greaterThan(1), reason: file.path);
        final corners = await _cornerAlphas(file);
        expect(corners, contains(0), reason: file.path);
      }
    }
  });

  test('ícones usam as formas nativas do Red por espécie', () {
    final pokemon =
        (_manifest()['pokemon'] as List).cast<Map<String, dynamic>>();
    final shapeByDex = {
      for (final entry in pokemon) entry['dex'] as int: entry['iconShape'],
    };
    expect(shapeByDex[1], 'grass'); // Bulbasaur
    expect(shapeByDex[4], 'mon'); // Charmander
    expect(shapeByDex[7], 'water'); // Squirtle
    expect(shapeByDex[10], 'bug'); // Caterpie
    expect(shapeByDex[16], 'bird'); // Pidgey
    expect(shapeByDex[19], 'quadruped'); // Rattata
    expect(shapeByDex[23], 'snake'); // Ekans
    expect(shapeByDex[25], 'fairy'); // Pikachu
    expect(shapeByDex[81], 'ball'); // Magnemite
    expect(shapeByDex[90], 'helix'); // Shellder
    expect(shapeByDex.values.toSet(), {
      'mon',
      'ball',
      'helix',
      'fairy',
      'bird',
      'water',
      'bug',
      'grass',
      'snake',
      'quadruped',
    });
  });
}
