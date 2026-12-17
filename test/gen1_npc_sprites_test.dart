import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.loadGen1();
    await Maps.loadGen1();
  });

  test('cada NPC Gen 1 usa o sprite real do Red', () {
    final manifest = jsonDecode(
      File('assets/images/chars/gen1/manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    final entries = manifest['sprites'] as List;
    final ids = {
      for (final entry in entries)
        if (entry is Map && entry['id'] is String) entry['id'] as String,
    };
    expect(ids, hasLength(67));

    final used = <String>{};
    for (final map in Maps.all.values) {
      for (final npc in map.npcs) {
        if (npc.sprite == 'static') continue;
        final sprite = npcSprite(npc);
        expect(ids.contains(sprite), isTrue,
            reason: '${map.id}/${npc.id}: $sprite');
        expect(
            File('assets/images/chars/gen1/$sprite.png').existsSync(), isTrue);
        used.add(sprite);
      }
    }
    expect(used.length, greaterThan(55));
  });

  test('slug do sprite preserva o nome do Red', () {
    expect(originalSpriteSlug('SPRITE_COOLTRAINER_F'), 'cooltrainer_f');
    expect(originalSpriteSlug('SPRITE_LINK_RECEPTIONIST'), 'link_receptionist');
    expect(originalSpriteSlug('SPRITE_GHOST'), 'monster');
  });
}
