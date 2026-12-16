import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _readJson(String path) =>
    jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>;

void main() {
  final manifest = _readJson('assets/data/audio_manifest.json');
  final entries = (manifest['entries'] as Map).cast<String, dynamic>();
  final speciesJson = _readJson('assets/data/gen1/species.json');
  final species = (speciesJson['species'] as List).cast<Map<String, dynamic>>();
  final byKey = {
    for (final sp in species) sp['key'] as String: sp,
  };

  final parents = <String, List<String>>{};
  for (final sp in species) {
    for (final raw in (sp['evolutions'] as List? ?? const [])) {
      final to = (raw as Map<String, dynamic>)['species'] as String?;
      if (to != null && byKey.containsKey(to)) {
        (parents[to] ??= <String>[]).add(sp['key'] as String);
      }
    }
  }

  int depthOf(String key, [Set<String> seen = const {}]) {
    if (seen.contains(key)) return 0;
    final ps = parents[key];
    if (ps == null || ps.isEmpty) return 0;
    return 1 +
        ps.map((p) => depthOf(p, {...seen, key})).reduce(
              (a, b) => a > b ? a : b,
            );
  }

  test('as 151 espécies têm grito fiel do pokered', () {
    expect(species.length, 151);
    final signatures = <int>{};
    for (final sp in species) {
      final slug = sp['slug'] as String;
      final key = 'cry_$slug';
      final entry = entries[key] as Map<String, dynamic>?;
      expect(entry, isNotNull, reason: 'grito ausente: $key');
      expect(entry!['kind'], 'cry', reason: key);
      expect(entry['source'], 'pokered', reason: key);
      expect(entry['sampleRate'], 16000, reason: key);
      expect(entry['channels'], 1, reason: key);
      expect(entry['duration'] as num, greaterThan(0), reason: key);
      final file = File('assets/audio/${entry['asset']}');
      expect(file.existsSync(), isTrue, reason: 'arquivo ausente: $key');
      signatures.add(Object.hashAll(file.readAsBytesSync()));
    }
    expect(signatures.length, species.length,
        reason: 'gritos Gen 1 deveriam ser únicos por espécie');
  });

  test('gritos Gen 1 guardam estágio evolutivo e forma do tipo', () {
    for (final sp in species) {
      final slug = sp['slug'] as String;
      final entry = entries['cry_$slug'] as Map<String, dynamic>;
      final expectedStage = depthOf(sp['key'] as String);
      expect(entry['stage'], expectedStage, reason: 'estágio de $slug');
      final types = (sp['types'] as List).cast<String>();
      expect(entry['form'], types.first.toLowerCase(),
          reason: 'forma de $slug');
    }
  });
}
