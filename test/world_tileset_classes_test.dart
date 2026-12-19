import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Future<Uint8List> _atlasRgba() async {
  final data = await rootBundle.load('assets/images/tilesets/gen1.png');
  final codec = await ui.instantiateImageCodec(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final pixels = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  return pixels!.buffer.asUint8List();
}

int _pixel(Uint8List rgba, int atlasWidth, int x, int y) {
  final i = (y * atlasWidth + x) * 4;
  return (rgba[i] << 16) | (rgba[i + 1] << 8) | rgba[i + 2];
}

Set<int> _tileColors(Uint8List rgba, int index) {
  final tx = (index % 64) * 16;
  final ty = (index ~/ 64) * 16;
  final out = <int>{};
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      out.add(_pixel(rgba, 1024, tx + x, ty + y));
    }
  }
  return out;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final manifest = _json('assets/data/gen1/map_tileset.json');

  test('atlas classifica todos os tiles em classes semânticas', () {
    expect(manifest['tileCount'], 869);
    expect(manifest['columns'], 64);
    expect(manifest['tileSize'], 16);
    final classes = (manifest['classes'] as Map).cast<String, int>();
    expect(classes.values.reduce((a, b) => a + b), 869);
    expect(classes.values.every((n) => n > 0), isTrue);
    for (final cls in [
      'grass',
      'tall_grass',
      'water',
      'tree',
      'path',
      'pavement',
      'roof',
      'wall',
      'window',
      'sign',
      'floor_tile',
      'cave_floor',
      'rock',
      'carpet',
    ]) {
      expect(classes[cls], greaterThan(0), reason: cls);
    }
    expect(classes.containsKey('unclassified'), isFalse);
  });

  testWidgets('cores do atlas seguem a classe de cada tile', (tester) async {
    late Uint8List rgba;
    await tester.runAsync(() async {
      rgba = await _atlasRgba();
    });
    expect(rgba.length, 1024 * 224 * 4);

    bool all(int tile, bool Function(int r, int g, int b) test) {
      for (final c in _tileColors(rgba, tile)) {
        final r = (c >> 16) & 0xff;
        final g = (c >> 8) & 0xff;
        final b = c & 0xff;
        if (!test(r, g, b)) return false;
      }
      return true;
    }

    // Árvores são verdes; grama/grama alta têm base clara quente e detalhe
    // verde (o campo não pode virar um bloco verde uniforme).
    expect(all(40, (r, g, b) => g > r && g > b), isTrue,
        reason: 'tile 40 (árvore) deveria ser verde');
    final tall = _tileColors(rgba, 1);
    expect(
      tall.any((c) =>
          ((c >> 8) & 0xff) > ((c >> 16) & 0xff) &&
          ((c >> 8) & 0xff) > (c & 0xff)),
      isTrue,
      reason: 'grama alta deveria ter detalhe verde',
    );
    expect(
      tall.any((c) =>
          ((c >> 16) & 0xff) >= ((c >> 8) & 0xff) &&
          ((c >> 16) & 0xff) > (c & 0xff)),
      isTrue,
      reason: 'grama alta deveria ter base clara/quente',
    );
    final grassTiles = [
      for (var i = 0; i < (manifest['tileClasses'] as List).length; i++)
        if ((manifest['tileClasses'] as List)[i] == 'grass') i,
    ];
    expect(grassTiles, isNotEmpty);
    expect(
      grassTiles.any((tile) => _tileColors(rgba, tile).any((c) =>
          ((c >> 8) & 0xff) > ((c >> 16) & 0xff) &&
          ((c >> 8) & 0xff) > (c & 0xff))),
      isTrue,
      reason: 'tiles de grama deveriam ter detalhe verde',
    );
    for (final tile in [3, 54]) {
      expect(all(tile, (r, g, b) => b > r), isTrue,
          reason: 'tile $tile deveria ser azul');
    }
    // Telhado é quente (vermelho), caminho/placa são claros e quentes.
    for (final tile in [43, 44, 45, 58]) {
      expect(all(tile, (r, g, b) => r > g && r > b), isTrue,
          reason: 'tile $tile deveria ser telhado vermelho');
    }
    expect(all(46, (r, g, b) => r > g && g > b), isTrue);
    // Pavimento é neutro (baixa saturação) e pedra/caverna são terrosos.
    expect(all(113, (r, g, b) => (r - b).abs() <= 28 && (g - b).abs() <= 28),
        isTrue);
    expect(all(289, (r, g, b) => r >= g && g >= b), isTrue);
    // Cada tile não é monocromático: usa pelo menos 2 tons da paleta.
    for (final tile in [1, 3, 39, 40, 43, 46, 54, 113, 289]) {
      expect(_tileColors(rgba, tile).length, greaterThanOrEqualTo(2),
          reason: 'tile $tile');
    }
  });

  test('25 capturas da galeria de mapas estão presentes', () {
    final maps = [
      'pallet_town',
      'viridian_city',
      'pewter_city',
      'cerulean_city',
      'vermilion_city',
      'lavender_town',
      'celadon_city',
      'fuchsia_city',
      'saffron_city',
      'cinnabar_island',
      'route_1',
      'route_2',
      'route_3',
      'route_4',
      'route_8',
      'route_9',
      'route_12',
      'route_17',
      'route_22',
      'route_23',
      'viridian_forest',
      'mt_moon_1f',
      'rock_tunnel_1f',
      'pokemon_tower_1f',
      'indigo_plateau',
    ];
    expect(maps, hasLength(25));
    for (final id in maps) {
      final file = File('docs/galeria/mapas_$id.png');
      expect(file.existsSync(), isTrue, reason: 'mapa $id');
      expect(file.lengthSync(), greaterThan(1000), reason: 'mapa $id');
    }
  });
}
