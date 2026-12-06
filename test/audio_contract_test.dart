import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final manifest = _readJson('assets/data/audio_manifest.json');
  final entries = (manifest['entries'] as Map).cast<String, dynamic>();
  final audioDir = Directory('assets/audio');
  final files = audioDir
      .listSync()
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .where((n) => n.endsWith('.wav'))
      .toSet();

  test('todo asset do manifesto existe em assets/audio', () {
    final referenced = <String>{};
    for (final e in entries.values) {
      final m = e as Map<String, dynamic>;
      final asset = m['asset'] as String;
      expect(files, contains(asset), reason: 'asset ausente: $asset');
      referenced.add(asset);
      final intro = m['intro'] as String?;
      if (intro != null) {
        expect(files, contains(intro), reason: 'intro ausente: $intro');
        referenced.add(intro);
      }
    }
    final orphans = files.difference(referenced);
    expect(orphans, isEmpty, reason: 'wavs sem entrada no manifesto: $orphans');
  });

  test('trilhas com intro usam par _intro/_loop', () {
    final withIntro = entries.values
        .cast<Map<String, dynamic>>()
        .where((e) => e['intro'] != null);
    expect(withIntro, isNotEmpty);
    for (final e in withIntro) {
      expect(e['asset'], endsWith('_loop.wav'));
      expect(e['intro'], endsWith('_intro.wav'));
      expect(e['loop'], isTrue);
    }
  });

  test('golpes referenciam apenas sfx existentes no manifesto', () {
    final anims = _readJson('assets/data/move_anims.json');
    final moves = (anims['moves'] as Map).cast<String, dynamic>();
    for (final entry in moves.entries) {
      final move = entry.value as Map<String, dynamic>;
      final ids = <String>{};
      final direct = move['sfx'] as String?;
      if (direct != null) ids.add(direct);
      for (final atom in (move['atoms'] as List? ?? const [])) {
        final a = atom as Map<String, dynamic>;
        if (a['kind'] == 'sfx' && a['sfx'] is String) {
          ids.add(a['sfx'] as String);
        }
      }
      for (final id in ids) {
        expect(entries.containsKey(id), isTrue,
            reason: 'golpe ${entry.key} usa sfx inexistente: $id');
      }
    }
  });

  test('SFX/cries a 16 kHz; BGM 22050 mono e leve', () {
    for (final name in files) {
      final bytes = File('assets/audio/$name').readAsBytesSync();
      final header = ByteData.sublistView(bytes);
      final channels = header.getUint16(22, Endian.little);
      final rate = header.getUint32(24, Endian.little);
      final bits = header.getUint16(34, Endian.little);
      expect(channels, 1, reason: '$name deve ser mono');
      if (name.startsWith('bgm_')) {
        expect(rate, 22050, reason: '$name deve ser 22050 Hz');
        expect(bits, 8, reason: '$name usa PCM 8-bit para caber na meta');
      } else if (name.startsWith('amb_')) {
        expect(rate, 22050, reason: '$name deve ser 22050 Hz');
        expect(bits, 8, reason: '$name usa PCM 8-bit para caber na meta');
      } else if (name.startsWith('sfx_') || name.startsWith('cry_')) {
        expect(rate, 16000, reason: '$name deve ser 16 kHz');
        expect(bits, 16, reason: '$name deve ser PCM 16-bit');
      } else {
        expect(rate, 22050, reason: '$name deve ser 22050 Hz');
        expect(bits, 16, reason: '$name deve ser PCM 16-bit');
      }
    }
  });

  test('áudio total cabe em 7 MB', () {
    final total = files
        .map((n) => File('assets/audio/$n').lengthSync())
        .fold<int>(0, (a, b) => a + b);
    expect(total, lessThanOrEqualTo(7 * 1000 * 1000));
  });

  test('ids de BGM esperados existem no manifesto', () {
    const required = [
      'bgm_title',
      'bgm_world',
      'bgm_route',
      'bgm_center',
      'bgm_battle_wild',
      'bgm_battle_trainer',
      'bgm_battle_leader',
      'bgm_victory',
      'bgm_victory_wild',
      'bgm_victory_trainer',
      'bgm_victory_leader',
    ];
    for (final id in required) {
      expect(entries.containsKey(id), isTrue, reason: 'BGM ausente: $id');
      expect(entries[id]['kind'], 'bgm');
    }
  });
}
