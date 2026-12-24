import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/ui/fx/red_font.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    RedFont.reset();
    await RedFont.load();
  });

  tearDownAll(RedFont.reset);

  Future<({ui.Image image, Map<String, dynamic> json})> loadAtlas() async {
    final raw = await rootBundle.loadString(RedFont.path);
    final json = jsonDecode(raw) as Map<String, dynamic>;
    final data = await rootBundle.load(json['image'] as String);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    final image = (await codec.getNextFrame()).image;
    return (image: image, json: json);
  }

  test('atlas cobre todos os glifos e respeita os limites da imagem', () async {
    final atlas = await loadAtlas();
    final json = atlas.json;
    final glyphs = json['glyphs'] as Map<String, dynamic>;
    expect(RedFont.isLoaded, isTrue);
    expect(json['cellW'], 8);
    expect(json['cellH'], 8);
    expect(json['lineHeight'], 8);
    expect(glyphs.length, json['meta']['glyphCount']);
    expect(atlas.image.width % 8, 0);
    expect(atlas.image.height % 8, 0);
    for (final entry in glyphs.entries) {
      final g = entry.value as Map<String, dynamic>;
      final x = (g['x'] as num).toInt();
      final y = (g['y'] as num).toInt();
      final w = (g['w'] as num).toInt();
      final h = (g['h'] as num).toInt();
      final advance = (g['advance'] as num).toInt();
      expect(w, 8, reason: entry.key);
      expect(h, 8, reason: entry.key);
      expect(advance, 8, reason: entry.key);
      expect(x, greaterThanOrEqualTo(0), reason: entry.key);
      expect(y, greaterThanOrEqualTo(0), reason: entry.key);
      expect(x + w, lessThanOrEqualTo(atlas.image.width), reason: entry.key);
      expect(y + h, lessThanOrEqualTo(atlas.image.height), reason: entry.key);
    }
  });

  test('strings PT/EN e ASCII têm todos os glifos no atlas', () async {
    for (final rune in List.generate(95, (i) => 0x20 + i)) {
      final ch = String.fromCharCode(rune);
      expect(RedFont.hasGlyph(ch), isTrue,
          reason: 'ASCII U+${rune.toRadixString(16)}');
    }
    for (final ch
        in 'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ♂♀…★○●±×¥—←↑→↓'
            .split('')) {
      expect(RedFont.hasGlyph(ch), isTrue, reason: ch);
    }
    for (final lang in ['pt', 'en']) {
      final raw = await rootBundle.loadString('assets/data/strings_$lang.json');
      final strings =
          ((jsonDecode(raw) as Map<String, dynamic>)['strings'] as Map)
              .values
              .whereType<String>();
      for (final value in strings) {
        final clean = value.replaceAll(RegExp(r'\{[^}]+\}'), '');
        for (final rune in clean.runes) {
          final ch = String.fromCharCode(rune);
          if (ch == '\n') continue;
          expect(RedFont.hasGlyph(ch), isTrue,
              reason: '$lang: "$ch" em "$value"');
        }
      }
    }
  });

  test('pares críticos são distinguíveis no atlas renderizado', () async {
    final atlas = await loadAtlas();
    final json = atlas.json;
    final image = atlas.image;
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    expect(data, isNotNull);
    final bytes = data!.buffer.asUint8List();
    final glyphs = json['glyphs'] as Map<String, dynamic>;

    List<int> mask(String ch) {
      final g = glyphs[ch] as Map<String, dynamic>;
      final gx = (g['x'] as num).toInt();
      final gy = (g['y'] as num).toInt();
      final out = <int>[];
      for (var y = 0; y < 8; y++) {
        for (var x = 0; x < 8; x++) {
          final px = ((gy + y) * image.width + gx + x) * 4;
          out.add(bytes[px + 3] > 0 ? 1 : 0);
        }
      }
      return out;
    }

    int distance(String a, String b) {
      final ma = mask(a);
      final mb = mask(b);
      var d = 0;
      for (var i = 0; i < ma.length; i++) {
        if (ma[i] != mb[i]) d++;
      }
      return d;
    }

    const pairs = [
      ('C', 'O'),
      ('B', '8'),
      ('G', '8'),
      ('G', '6'),
      ('E', 'F'),
      ('I', 'L'),
      ('1', 'I'),
      ('O', '0'),
      ('S', '5'),
      ('Z', '2'),
    ];
    for (final (a, b) in pairs) {
      expect(distance(a, b), greaterThanOrEqualTo(6),
          reason: '"$a" e "$b" ficaram parecidos no atlas');
    }
    for (final ch in glyphs.keys) {
      if (ch == ' ') continue;
      expect(mask(ch).any((p) => p == 1), isTrue, reason: 'glifo vazio: $ch');
    }
  });

  test('largura, escala inteira e quebra respeitam 8 px por glifo', () {
    expect(RedFont.textWidth('CHARMANDER'), 80);
    expect(RedFont.textWidth('CAPT.'), 40);
    expect(RedFont.textWidth('B: SAIR'), 56);
    expect(RedFont.textWidth('A', scale: 2), 16);
    expect(RedFont.lineHeight, 8);

    final lines =
        RedFont.wrap('UM TEXTO COMPRIDO PARA TESTAR A QUEBRA', maxWidth: 80);
    expect(lines.join(' ').replaceAll(RegExp(r'\s+'), ' '),
        'UM TEXTO COMPRIDO PARA TESTAR A QUEBRA');
    for (final line in lines) {
      expect(RedFont.textWidth(line), lessThanOrEqualTo(80));
    }

    final clipped = RedFont.wrap(
      'PRIMEIRA LINHA SEGUNDA LINHA TERCEIRA LINHA',
      maxWidth: 80,
      maxLines: 2,
    );
    expect(clipped.length, 2);
    expect(clipped.last.endsWith('…'), isTrue);
  });
}
