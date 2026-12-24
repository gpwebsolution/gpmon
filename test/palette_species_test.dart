import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data/gen1_loader.dart';
import 'package:gpmon/ui/fx/creature_sprite.dart';
import 'package:gpmon/ui/fx/palette.dart';
import 'package:gpmon/ui/fx/palette_image.dart';
import 'package:gpmon/ui/gb.dart';

Map<String, dynamic> _json(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

Color _hex(String value) {
  final h = value.replaceFirst('#', '');
  return Color(0xFF000000 | int.parse(h, radix: 16));
}

double _luminance(Color c) =>
    0.299 * c.r * 255 + 0.587 * c.g * 255 + 0.114 * c.b * 255;

List<Color> _colors(Object? raw) =>
    (raw as List).cast<String>().map(_hex).toList(growable: false);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final speciesDoc = _json('assets/data/gen1/species_colors.json');
  final trainerDoc = _json('assets/data/gen1/trainer_colors.json');
  final speciesRaw =
      (speciesDoc['species'] as List).cast<Map<String, dynamic>>();

  test('151 espécies têm paleta de 4 tons com luminância decrescente', () {
    expect(speciesRaw, hasLength(151));
    expect(speciesRaw.map((e) => e['dex'] as int).toSet(), hasLength(151));
    expect(speciesRaw.map((e) => e['dex'] as int).toList(),
        List<int>.generate(151, (i) => i + 1));
    final palettes = speciesDoc['palettes'] as Map<String, dynamic>;
    var custom = 0;
    for (final entry in speciesRaw) {
      final dex = entry['dex'] as int;
      final colors = _colors(entry['colors']);
      expect(colors, hasLength(4), reason: 'dex $dex');
      for (var i = 0; i < 3; i++) {
        expect(_luminance(colors[i]), greaterThan(_luminance(colors[i + 1])),
            reason: 'dex $dex tom $i');
      }
      expect(entry['source'], anyOf('sgb', 'custom'), reason: 'dex $dex');
      if (entry['source'] == 'custom') custom++;
      final name = entry['palette'] as String;
      expect(palettes[name], isNotNull, reason: 'dex $dex');
      expect(_colors(palettes[name]), colors, reason: 'dex $dex');
    }
    expect(custom, greaterThan(0));
  });

  test('paletas icônicas e overrides seguem o Red', () {
    final byDex = {
      for (final entry in speciesRaw) entry['dex'] as int: entry,
    };
    expect(byDex[1]!['palette'], 'PAL_GREENMON'); // Bulbasaur
    expect(byDex[4]!['palette'], 'PAL_REDMON'); // Charmander
    expect(byDex[7]!['palette'], 'PAL_CYANMON'); // Squirtle
    expect(byDex[25]!['palette'], 'PAL_YELLOWMON'); // Pikachu
    expect(byDex[94]!['palette'], 'PAL_PURPLEMON'); // Gengar
    expect(byDex[130]!['palette'], 'PAL_BLUEMON'); // Gyarados
    expect(byDex[133]!['source'], 'custom'); // Eevee
    expect(byDex[124]!['source'], 'custom'); // Jynx
    expect(byDex[150]!['source'], 'custom'); // Mewtwo
  });

  test('47 classes de treinador têm paleta manual válida', () {
    final trainers =
        (trainerDoc['trainers'] as List).cast<Map<String, dynamic>>();
    expect(trainers, hasLength(47));
    expect(trainers.map((e) => e['number'] as int).toSet(), hasLength(47));
    final classes = (_json('assets/data/gen1/trainers.json')['classes'] as List)
        .cast<Map<String, dynamic>>();
    final classByNumber = {for (final c in classes) c['id'] as int: c};
    for (final entry in trainers) {
      final number = entry['number'] as int;
      expect(entry['source'], 'custom');
      expect(entry['class'],
          (classByNumber[number]!['key'] as String).toLowerCase());
      final colors = _colors(entry['colors']);
      expect(colors, hasLength(4), reason: 'treinador $number');
      for (var i = 0; i < 3; i++) {
        expect(_luminance(colors[i]), greaterThan(_luminance(colors[i + 1])),
            reason: 'treinador $number tom $i');
      }
    }
  });

  test('runtime carrega paletas de espécies e treinadores', () async {
    final data = await Gen1DataLoader().load();
    expect(data.species, hasLength(151));
    for (final sp in data.species.values) {
      expect(sp.palette, hasLength(4), reason: sp.id);
    }
    expect(data.species['charmander']!.palette!.first, isNot(GbTones.lightest));
    for (final trainer in data.trainers.values) {
      expect(trainer.palette, hasLength(4), reason: trainer.id);
    }
  });

  test('recolore os 4 tons DMG preservando transparência', () {
    final rgba = Uint8List.fromList([
      155, 188, 15, 255, // tom 0
      139, 172, 15, 255, // tom 1
      48, 98, 48, 255, // tom 2
      15, 56, 15, 255, // tom 3
      0, 0, 0, 0, // transparente
    ]);
    final palette = [
      const Color(0xFFFFEFFF),
      const Color(0xFFFFA552),
      const Color(0xFFD65231),
      const Color(0xFF181010),
    ];
    final out = recolorDmgRgba(rgba, palette);
    expect(out.sublist(0, 4), [255, 239, 255, 255]);
    expect(out.sublist(4, 8), [255, 165, 82, 255]);
    expect(out.sublist(8, 12), [214, 82, 49, 255]);
    expect(out.sublist(12, 16), [24, 16, 16, 255]);
    expect(out.sublist(16, 20), [0, 0, 0, 0]);
    expect(() => recolorDmgRgba(rgba, palette.take(3).toList()),
        throwsArgumentError);
  });

  testWidgets('imagem recolorida usa exatamente as cores da paleta',
      (tester) async {
    final palette = [
      const Color(0xFFFFEFFF),
      const Color(0xFFFFA552),
      const Color(0xFFD65231),
      const Color(0xFF181010),
    ];
    PaletteImageCache.clear();
    addTearDown(PaletteImageCache.clear);
    late ui.Image image;
    await tester.runAsync(() async {
      image = await PaletteImageCache.imageFor(
        'assets/images/pokemon/front/004.png',
        palette,
      );
      final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final data = bytes!.buffer.asUint8List();
      final allowed = {
        for (final c in palette)
          ((c.r * 255).round() << 16) |
              ((c.g * 255).round() << 8) |
              (c.b * 255).round(),
      };
      final found = <int>{};
      for (var i = 0; i + 3 < data.length; i += 4) {
        if (data[i + 3] == 0) continue;
        found.add((data[i] << 16) | (data[i + 1] << 8) | data[i + 2]);
      }
      expect(found, isNotEmpty);
      expect(allowed.containsAll(found), isTrue);
      expect(found.length, greaterThan(1));
    });
  });

  test('modo GB resolve cores para os quatro tons exatos', () {
    expect(PaletteService.resolveColor(PaletteMode.gb, Colors.white),
        GbTones.lightest);
    expect(PaletteService.resolveColor(PaletteMode.gb, Colors.black),
        GbTones.darkest);
    expect(PaletteService.resolveColor(PaletteMode.gb, const Color(0x80306230)),
        GbTones.dark.withValues(alpha: 0x80 / 255));
    expect(
        PaletteService.resolveColor(PaletteMode.sgb, Colors.red), Colors.red);
  });

  testWidgets('modo GB ignora a paleta da espécie e usa os tons DMG',
      (tester) async {
    const palette = [
      Color(0xFFFF0000),
      Color(0xFF00FF00),
      Color(0xFF0000FF),
      Color(0xFF000000),
    ];
    await tester.pumpWidget(
      PaletteService.apply(
        PaletteMode.gb,
        const Directionality(
          textDirection: TextDirection.ltr,
          child: PixelImage('assets/images/pokemon/front/004.png',
              size: 32, palette: palette),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(PaletteImage), findsOneWidget);
    final image = tester.widget<PaletteImage>(find.byType(PaletteImage));
    expect(image.palette, GbTones.list);
  });

  testWidgets('creature sprite propaga a paleta para o PixelImage',
      (tester) async {
    const palette = [
      Color(0xFFFF0000),
      Color(0xFF00FF00),
      Color(0xFF0000FF),
      Color(0xFF000000),
    ];
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: CreatureSprite(
          asset: 'assets/images/pokemon/front/004.png',
          size: 32,
          idle: false,
          shadow: false,
          palette: palette,
        ),
      ),
    );
    final pixel = tester.widget<PixelImage>(find.byType(PixelImage));
    expect(pixel.palette, palette);
  });
}
