import 'dart:convert';
import 'dart:io';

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
