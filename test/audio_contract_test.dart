import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

double _wavDuration(String path) {
  final bytes = File(path).readAsBytesSync();
  final header = ByteData.sublistView(bytes);
  final channels = header.getUint16(22, Endian.little);
  final rate = header.getUint32(24, Endian.little);
  final bits = header.getUint16(34, Endian.little);
  var offset = 12;
  while (offset + 8 <= bytes.length) {
    final id = String.fromCharCodes(bytes.sublist(offset, offset + 4));
    final size = header.getUint32(offset + 4, Endian.little);
    if (id == 'data') {
      return size / (rate * channels * (bits ~/ 8));
    }
    offset += 8 + size + (size.isOdd ? 1 : 0);
  }
  throw StateError('sem chunk data: $path');
}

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

  test('cries têm estágio/forma e duração cresce por linha evolutiva', () {
    final speciesJson = _readJson('assets/data/species.json');
    final species =
        (speciesJson['species'] as List).cast<Map<String, dynamic>>();
    final parents = <String, List<String>>{};
    for (final sp in species) {
      for (final raw in (sp['evolutions'] as List? ?? const [])) {
        final to = (raw as Map<String, dynamic>)['to'] as String?;
        if (to != null) {
          (parents[to] ??= <String>[]).add(sp['id'] as String);
        }
      }
    }

    // Evolução por pedra pode ramificar (mais de um pai). O estágio é a maior
    // profundidade entre os caminhos e a linhagem canônica é a mais longa.
    int depthOf(String id) {
      final ps = parents[id];
      if (ps == null || ps.isEmpty) return 0;
      var best = 0;
      for (final p in ps) {
        final d = 1 + depthOf(p);
        if (d > best) best = d;
      }
      return best;
    }

    int stageOf(String id) => depthOf(id);

    String rootOf(String id) {
      final ps = parents[id];
      if (ps == null || ps.isEmpty) return id;
      var best = ps.first;
      var bestDepth = depthOf(best);
      for (final p in ps.skip(1)) {
        final d = depthOf(p);
        if (d > bestDepth) {
          best = p;
          bestDepth = d;
        }
      }
      return rootOf(best);
    }

    final forms = <String>{};
    final signatures = <int>{};
    final durations = <String, double>{};
    for (final sp in species) {
      final id = sp['id'] as String;
      final key = 'cry_$id';
      expect(entries.containsKey(key), isTrue, reason: 'cry ausente: $key');
      final entry = entries[key] as Map<String, dynamic>;
      expect(entry['kind'], 'cry', reason: key);
      final expectedStage = sp['rarity'] == 'legendary' ? 2 : stageOf(id);
      expect(entry['stage'], expectedStage, reason: 'estágio de $key');
      final form = entry['form'] as String?;
      expect(form, isNotNull, reason: 'forma de $key');
      forms.add(form!);
      final path = 'assets/audio/${entry['asset']}';
      signatures.add(Object.hashAll(File(path).readAsBytesSync()));
      durations[key] = _wavDuration(path);
    }
    expect(forms.length, greaterThanOrEqualTo(4),
        reason: 'timbre pouco variado entre tipos');
    expect(signatures.length, species.length,
        reason: 'cries deveriam ser únicos por espécie');

    final families = <String, List<String>>{};
    for (final sp in species) {
      final id = sp['id'] as String;
      families.putIfAbsent(rootOf(id), () => []).add(id);
    }
    int stage(String id) => entries['cry_$id']['stage'] as int;
    for (final ids in families.values) {
      ids.sort((a, b) => stage(a).compareTo(stage(b)));
      for (var i = 1; i < ids.length; i++) {
        expect(durations['cry_${ids[i]}']!,
            greaterThan(durations['cry_${ids[i - 1]}']!),
            reason: 'estágio ${ids[i]} deveria durar mais que ${ids[i - 1]}');
      }
    }
  });

  test('SFX de UI cobrem cursor/select/cancel/erro/save', () {
    const ids = [
      'sfx_cursor',
      'sfx_select',
      'sfx_cancel',
      'sfx_menu_error',
      'sfx_save',
    ];
    for (final id in ids) {
      expect(entries.containsKey(id), isTrue, reason: 'SFX de UI ausente: $id');
    }
    final ui = Directory('lib/ui')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    for (final id in ids) {
      expect(ui.contains("'$id'"), isTrue, reason: 'UI não usa $id');
    }
    expect(ui.contains("'sfx_move'"), isFalse,
        reason: 'UI ainda usa o som antigo sfx_move');
  });

  test('SFX de moeda existe e é usado na loja/recompensa', () {
    expect(entries.containsKey('sfx_coin'), isTrue);
    final src = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    expect(src.contains("'sfx_coin'"), isTrue);
  });

  test('jingles de encontro e de criatura rara existem', () {
    for (final id in ['jingle_encounter', 'jingle_rare']) {
      expect(entries.containsKey(id), isTrue, reason: 'jingle ausente: $id');
      expect(entries[id]['kind'], 'jingle');
    }
    expect(entries['jingle_rare']['asset'],
        isNot(entries['jingle_encounter']['asset']));
  });

  test('ids de BGM esperados existem no manifesto', () {
    const required = [
      'bgm_title',
      'bgm_world',
      'bgm_city',
      'bgm_forest',
      'bgm_cave',
      'bgm_league',
      'bgm_legendary',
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
