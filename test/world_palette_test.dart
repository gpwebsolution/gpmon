import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

const _tile = 16;

Map<String, dynamic> _jsonFile(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Future<Uint8List> _decodeAsset(String asset) async {
  final data = await rootBundle.load(asset);
  final codec = await ui.instantiateImageCodec(
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
  );
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final pixels = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final width = image.width;
  final height = image.height;
  image.dispose();
  codec.dispose();
  final out = Uint8List(4 + pixels!.lengthInBytes);
  final header = ByteData.sublistView(out, 0, 4);
  header.setUint16(0, width);
  header.setUint16(2, height);
  out.setRange(
    4,
    out.length,
    pixels.buffer.asUint8List(pixels.offsetInBytes, pixels.lengthInBytes),
  );
  return out;
}

int _width(Uint8List raw) => ByteData.sublistView(raw, 0, 4).getUint16(0);
int _height(Uint8List raw) => ByteData.sublistView(raw, 0, 4).getUint16(2);
int _offset(Uint8List raw, int x, int y, int imageWidth) =>
    4 + (y * imageWidth + x) * 4;

double _luminance(int r, int g, int b) => 0.299 * r + 0.587 * g + 0.114 * b;

/// Mesma métrica de `tools/build_map_palettes.py` (colorsys.rgb_to_hsv).
bool _isGreen(int r, int g, int b) {
  final rn = r / 255.0;
  final gn = g / 255.0;
  final bn = b / 255.0;
  final maxc = math.max(rn, math.max(gn, bn));
  final minc = math.min(rn, math.min(gn, bn));
  final delta = maxc - minc;
  final s = maxc == 0 ? 0.0 : delta / maxc;
  final v = maxc;
  if (delta == 0) return false;
  double h;
  if (maxc == rn) {
    h = ((gn - bn) / delta) % 6;
  } else if (maxc == gn) {
    h = (bn - rn) / delta + 2;
  } else {
    h = (rn - gn) / delta + 4;
  }
  h /= 6;
  if (h < 0) h += 1;
  return h >= 60 / 360 && h <= 180 / 360 && s > 0.12 && v > 0.10;
}

double _greenRatio(
  Map<String, dynamic> map,
  Uint8List atlas,
) {
  final width = map['width'] as int;
  final height = map['height'] as int;
  final atlasWidth = _width(atlas);
  final layers = {
    for (final layer in (map['layers'] as List).cast<Map>())
      layer['name'] as String: layer['data'] as List?,
  };
  final pixels = Uint8List(width * height * _tile * _tile * 4);
  for (final name in ['ground', 'above', 'shadow']) {
    final data = layers[name];
    if (data == null) continue;
    for (var i = 0; i < width * height; i++) {
      final index = data[i];
      if (index is! int || index < 0) continue;
      final sx = (index % 64) * _tile;
      final sy = (index ~/ 64) * _tile;
      final dx = (i % width) * _tile;
      final dy = (i ~/ width) * _tile;
      final rowBytes = width * _tile * 4;
      for (var y = 0; y < _tile; y++) {
        final src = _offset(atlas, sx, sy + y, atlasWidth);
        final dst = (dy + y) * rowBytes + dx * 4;
        pixels.setRange(dst, dst + _tile * 4, atlas, src);
      }
    }
  }
  var green = 0;
  final total = width * height * _tile * _tile;
  for (var i = 0; i < total * 4; i += 4) {
    if (_isGreen(pixels[i], pixels[i + 1], pixels[i + 2])) green++;
  }
  return green / total;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final paletteDoc = _jsonFile('assets/data/gen1/map_palettes.json');
  final budgetDoc = _jsonFile('assets/data/gen1/green_budget.json');
  final manifest = _jsonFile('assets/data/gen1/map_tileset.json');
  final palettes = (paletteDoc['meta']['palettes'] as List).cast<String>();
  final mapPalettes = (paletteDoc['maps'] as Map).cast<String, String>();
  final budget = (budgetDoc['maps'] as Map).cast<String, Map>();

  test('map_palettes cobre todos os mapas reais com paletas conhecidas', () {
    expect(palettes, contains('route'));
    expect(palettes.length, 14);
    expect(mapPalettes.length, 222);
    expect(paletteDoc['meta']['atlasPattern'], 'gen1_{palette}.png');
    expect(paletteDoc['meta']['dmgAtlas'], 'gen1_dmg.png');
    final realMaps = Directory('assets/maps/gen1')
        .listSync()
        .whereType<File>()
        .map((f) => f.uri.pathSegments.last)
        .where((n) => n.endsWith('.json') && n != 'index.json')
        .map((n) => n.substring(0, n.length - 5))
        .toSet();
    expect(mapPalettes.keys.toSet(), realMaps);
    for (final entry in mapPalettes.entries) {
      expect(palettes, contains(entry.value), reason: entry.key);
    }
    expect(mapPalettes['pallet_town'], 'pallet');
    expect(mapPalettes['viridian_city'], 'viridian');
    expect(mapPalettes['pewter_city'], 'pewter');
    expect(mapPalettes['cerulean_city'], 'cerulean');
    expect(mapPalettes['lavender_town'], 'lavender');
    expect(mapPalettes['vermilion_city'], 'vermilion');
    expect(mapPalettes['celadon_city'], 'celadon');
    expect(mapPalettes['fuchsia_city'], 'fuchsia');
    expect(mapPalettes['saffron_city'], 'saffron');
    expect(mapPalettes['cinnabar_island'], 'cinnabar');
    expect(mapPalettes['route_1'], 'route');
    expect(mapPalettes['viridian_forest'], 'route');
    expect(mapPalettes['mt_moon_1f'], 'cave');
    expect(mapPalettes['pokemon_tower_1f'], 'graymon');
  });

  testWidgets('atlases existem, variam por paleta e DMG usa 4 tons',
      (tester) async {
    late Map<String, Uint8List> atlases;
    late Uint8List rawBase;
    await tester.runAsync(() async {
      rawBase = await _decodeAsset('assets/images/tilesets/gen1.png');
      atlases = {
        for (final key in palettes)
          key: await _decodeAsset('assets/images/tilesets/gen1_$key.png'),
      };
    });
    final baseWidth = _width(rawBase);
    final baseHeight = _height(rawBase);
    expect(baseWidth, 1024);
    expect(baseHeight, 224);
    final routeBytes = atlases['route']!;
    for (final key in palettes) {
      final atlas = atlases[key]!;
      expect(_width(atlas), baseWidth, reason: key);
      expect(_height(atlas), baseHeight, reason: key);
      final distinct = <int>{};
      var minLum = 255.0;
      var maxLum = 0.0;
      for (var i = 4; i < atlas.length; i += 4) {
        distinct.add((atlas[i] << 16) | (atlas[i + 1] << 8) | atlas[i + 2]);
        final lum = _luminance(atlas[i], atlas[i + 1], atlas[i + 2]);
        if (lum < minLum) minLum = lum;
        if (lum > maxLum) maxLum = lum;
      }
      expect(distinct.length, greaterThan(80), reason: '$key $distinct');
      expect(maxLum - minLum, greaterThan(120), reason: key);
      if (key != 'route') {
        expect(atlas, isNot(equals(routeBytes)), reason: '$key == route');
      }
    }

    late Uint8List dmg;
    await tester.runAsync(() async {
      dmg = await _decodeAsset('assets/images/tilesets/gen1_dmg.png');
      // Decodifica também o atlas base via File para confirmar PNG real.
      final base = await _decodeAsset('assets/images/tilesets/gen1.png');
      expect(_width(base), 1024);
    });
    expect(_width(dmg), 1024);
    const tones = {
      0x9BBC0F,
      0x8BAC0F,
      0x306230,
      0x0F380F,
    };
    final seen = <int>{};
    for (var i = 4; i < dmg.length; i += 4) {
      if (dmg[i + 3] == 0) continue;
      final c = (dmg[i] << 16) | (dmg[i + 1] << 8) | dmg[i + 2];
      seen.add(c);
      expect(tones, contains(c));
    }
    expect(seen, tones);
  });

  testWidgets('contraste de luminância entre tons por classe do atlas',
      (tester) async {
    final tileClasses = (manifest['tileClasses'] as List).cast<String>();
    expect(tileClasses.length, manifest['tileCount']);
    final classes = tileClasses.toSet();
    expect(classes, isNot(contains('')));
    final required = {
      'grass',
      'tall_grass',
      'flower',
      'tree',
      'water',
      'path',
      'pavement',
      'roof',
      'wall',
      'floor_tile',
      'floor_wood',
      'cave_floor',
      'cave_wall',
      'rock',
      'carpet',
      'sign',
    };
    expect(required.difference(classes), isEmpty);
    const strong = {
      'grass',
      'tall_grass',
      'tree',
      'water',
      'path',
      'pavement',
      'roof',
      'wall',
      'floor_tile',
      'floor_wood',
      'cave_floor',
      'rock',
      'sign',
    };

    late Uint8List atlas;
    await tester.runAsync(() async {
      atlas = await _decodeAsset('assets/images/tilesets/gen1_route.png');
    });
    final atlasWidth = _width(atlas);
    final byClass = <String, Set<int>>{};
    final lumByClass = <String, List<double>>{};
    for (var index = 0; index < tileClasses.length; index++) {
      final cls = tileClasses[index];
      final colors = byClass.putIfAbsent(cls, () => <int>{});
      final lums = lumByClass.putIfAbsent(cls, () => <double>[]);
      final sx = (index % 64) * _tile;
      final sy = (index ~/ 64) * _tile;
      for (var y = 0; y < _tile; y++) {
        for (var x = 0; x < _tile; x++) {
          final i = _offset(atlas, sx + x, sy + y, atlasWidth);
          final r = atlas[i], g = atlas[i + 1], b = atlas[i + 2];
          colors.add((r << 16) | (g << 8) | b);
          lums.add(_luminance(r, g, b));
        }
      }
    }
    for (final cls in classes) {
      final lums = lumByClass[cls]!;
      final spread = lums.reduce(math.max) - lums.reduce(math.min);
      if (cls == 'shadow') continue;
      expect(byClass[cls]!.length, greaterThanOrEqualTo(2), reason: cls);
      expect(spread, greaterThanOrEqualTo(strong.contains(cls) ? 100 : 60),
          reason: '$cls: contraste $spread');
    }
  });

  testWidgets('orçamento de verde por mapa principal é respeitado',
      (tester) async {
    final mainMaps = budget.keys.toList();
    expect(mainMaps.length, 25);
    final atlasCache = <String, Uint8List>{};
    final real = <String, double>{};
    await tester.runAsync(() async {
      for (final id in mainMaps) {
        final key = budget[id]!['palette'] as String;
        expect(palettes, contains(key), reason: id);
        final atlas = atlasCache[key] ??=
            await _decodeAsset('assets/images/tilesets/gen1_$key.png');
        real[id] = _greenRatio(
          _jsonFile('assets/maps/gen1/$id.json'),
          atlas,
        );
      }
    });
    for (final id in mainMaps) {
      final entry = budget[id]!;
      final maxGreen = (entry['maxGreen'] as num).toDouble();
      final expectedMeasured = (entry['measured'] as num).toDouble();
      expect(real[id]!, closeTo(expectedMeasured, 0.002),
          reason: '$id: rode tools/build_map_palettes.py');
      expect(real[id]!, lessThanOrEqualTo(maxGreen + 1e-9),
          reason: '$id: verde ${real[id]} > $maxGreen');
    }
    // Casos de controle: campo claro não pode voltar a ser "tudo verde".
    expect(real['pallet_town']!, lessThan(0.30));
    expect(real['route_1']!, lessThan(0.35));
    expect(real['mt_moon_1f']!, lessThan(0.10));
    expect(real['pokemon_tower_1f']!, lessThan(0.10));
  });
}
