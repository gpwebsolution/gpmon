import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _manifest() => jsonDecode(
      File('assets/images/trainers/manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;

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

  test('47 retratos nativos de treinador com manifesto', () {
    final doc = _manifest();
    final meta = doc['meta'] as Map<String, dynamic>;
    expect(meta['count'], 47);
    expect(meta['portraitSize'], 56);
    expect(meta['source'], 'pret/pokered');
    expect((meta['pokeredCommit'] as String).length, 40);

    final trainers = (doc['trainers'] as List).cast<Map<String, dynamic>>();
    expect(trainers, hasLength(47));
    expect(trainers.map((t) => t['number']).toSet(), hasLength(47));
    expect(trainers.map((t) => t['key']).toSet(), hasLength(47));

    for (final entry in trainers) {
      final portrait = File(entry['portrait'] as String);
      expect(portrait.existsSync(), isTrue, reason: portrait.path);
      expect(_pngSize(portrait), (56, 56), reason: portrait.path);
      expect(entry['source'] as String, startsWith('pret/pokered@'));
    }
  });

  test('retratos têm 4 tons opacos no máximo e fundo transparente', () async {
    final doc = _manifest();
    final trainers = (doc['trainers'] as List).cast<Map<String, dynamic>>();
    for (final entry in trainers) {
      final file = File(entry['portrait'] as String);
      final tones = await _opaqueTones(file);
      expect(tones.length, lessThanOrEqualTo(4), reason: file.path);
      expect(tones.length, greaterThan(1), reason: file.path);
      final corners = await _cornerAlphas(file);
      expect(corners, contains(0), reason: file.path);
    }
  });
}
