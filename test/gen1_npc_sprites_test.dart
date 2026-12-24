import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world/walk_animation.dart';
import 'package:gpmon/game/world_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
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

  test('folhas de NPC são horizontais (8 poses em 128x16)', () {
    final dir = Directory('assets/images/chars/gen1');
    for (final file in dir.listSync().whereType<File>()) {
      if (!file.path.endsWith('.png')) continue;
      final bytes = file.readAsBytesSync();
      final header = ByteData.sublistView(Uint8List.fromList(bytes), 16, 24);
      expect(header.getUint32(0), 128, reason: file.path);
      expect(header.getUint32(4), 16, reason: file.path);
    }
  });

  test('quadro de NPC aponta para a pose horizontal correta', () {
    final down = actorSheetSourceRect(
      const WalkPose(frame: 0, mirror: false),
      horizontal: true,
    );
    final left = actorSheetSourceRect(
      const WalkPose(frame: 4, mirror: false),
      horizontal: true,
    );
    final right = actorSheetSourceRect(
      const WalkPose(frame: 7, mirror: true),
      horizontal: true,
    );
    expect(down, const Rect.fromLTWH(0, 0, 16, 16));
    expect(left, const Rect.fromLTWH(64, 0, 16, 16));
    expect(right, const Rect.fromLTWH(112, 0, 16, 16));

    final walkedDown = actorSheetSourceRect(
      const WalkPose(frame: 3, mirror: false),
      horizontal: false,
    );
    expect(walkedDown, const Rect.fromLTWH(0, 48, 16, 16));
  });
}
