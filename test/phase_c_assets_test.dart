import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

class _Pixels {
  _Pixels(this.width, this.height, this.rgba);
  final int width;
  final int height;
  final List<int> rgba;

  Set<int> opaqueColors() {
    final colors = <int>{};
    for (var i = 0; i + 3 < rgba.length; i += 4) {
      if (rgba[i + 3] == 0) continue;
      colors.add((rgba[i] << 16) | (rgba[i + 1] << 8) | rgba[i + 2]);
    }
    return colors;
  }
}

Future<_Pixels> _load(File file) async {
  final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
  final frame = await codec.getNextFrame();
  final image = frame.image;
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final rgba = data!.buffer.asUint8List().toList(growable: false);
  final w = image.width;
  final h = image.height;
  image.dispose();
  codec.dispose();
  return _Pixels(w, h, rgba);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ícones de item da Fase C são 16x16 com alpha binário', () async {
    final items = Directory('assets/images/items')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.png'))
        .toList();
    expect(items, isNotEmpty);
    for (final file in items) {
      final p = await _load(file);
      expect((p.width, p.height), (16, 16), reason: file.path);
      for (var i = 3; i < p.rgba.length; i += 4) {
        expect(p.rgba[i], anyOf(0, 255),
            reason: 'alpha parcial em ${file.path}');
      }
    }
  });

  test('Poké Bolas têm cores distintas por variante', () async {
    Future<Set<int>> colors(String id) async =>
        (await _load(File('assets/images/items/$id.png'))).opaqueColors();

    final poke = await colors('ball');
    final great = await colors('ball_great');
    final ultra = await colors('ball_ultra');
    final master = await colors('ball_master');

    const dark = 0x1B241A;
    const white = 0xF8F8E8;
    for (final ball in [poke, great, ultra, master]) {
      expect(ball, contains(dark), reason: 'contorno escuro');
      expect(ball, contains(white), reason: 'banda branca');
    }
    expect(poke, contains(0xE03030), reason: 'vermelha');
    expect(great, contains(0x3060C0), reason: 'azul');
    expect(ultra, contains(0xF0C020), reason: 'amarela');
    expect(master, contains(0x8030C0), reason: 'roxa');
    expect([poke, great, ultra, master].map((s) => s.toString()).toSet(),
        hasLength(4));
  });

  test('folhas de esfera 8x8 e ícones 16x16 sem alpha parcial', () async {
    final fx = Directory('assets/images/fx')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.contains('/sphere_') && f.path.endsWith('.png'))
        .toList();
    expect(fx, isNotEmpty);
    for (final file in fx) {
      final p = await _load(file);
      final isIcon = file.path.contains('_icon');
      expect((p.width, p.height), isIcon ? (16, 16) : (96, 8),
          reason: file.path);
      for (var i = 3; i < p.rgba.length; i += 4) {
        expect(p.rgba[i], anyOf(0, 255),
            reason: 'alpha parcial em ${file.path}');
      }
    }
    for (final name in [
      'sphere_poke.png',
      'sphere_poke_icon.png',
      'sphere_safari.png',
      'sphere_safari_icon.png',
    ]) {
      expect(File('assets/images/fx/$name').existsSync(), isTrue, reason: name);
    }
  });
}
