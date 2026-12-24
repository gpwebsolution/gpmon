import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/ui/fx/atlas.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await FxAtlas.load();
  });

  test('atlas carrega e cobre os grupos essenciais', () {
    expect(FxAtlas.isLoaded, isTrue);
    expect(FxAtlas.images.length, greaterThanOrEqualTo(10));
    expect(FxAtlas.sprites.length, greaterThan(100));
    const required = [
      'sphere_poke_closed',
      'sphere_poke_icon',
      'sphere_safari_closed',
      'sphere_safari_icon',
      'sphere_great_closed',
      'sphere_ultra_icon',
      'sphere_master_icon',
      'sphere_ember_closed',
      'sphere_leaf_icon',
      'flame',
      'star_large',
      'leaf',
      'bolt_a',
      'psychic_ring',
      'zzz_large',
      'send_cloud',
      'explosion',
      'capture_thread',
      'trainer_player_back',
      'trainer_leader_fire',
      'trainer_champion',
      'hud_box_tl',
      'hud_hp_green_left',
      'hud_exp_fill',
      'hud_status_psn',
      'world_water',
      'world_door',
      'world_stairs',
      'world_heal_machine',
      'world_player',
      'world_player_special',
      'world_plate',
      'world_sign',
      'world_shop',
      'world_miner',
      'world_elite',
      'world_champion',
    ];
    for (final name in required) {
      expect(FxAtlas.maybe(name), isNotNull, reason: 'faltou $name');
    }
  });

  test('player de costas tem 5 frames de arremesso', () {
    final s = FxAtlas.sprite('trainer_player_back');
    expect(s.frames, 5);
    expect(s.w, 56);
    expect(s.h, 56);
  });

  test('todos os sprites cabem nas imagens do atlas', () async {
    final images = <String, ui.Image>{};
    for (final path in FxAtlas.images.values) {
      final data = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      images[path] = (await codec.getNextFrame()).image;
    }
    for (final s in FxAtlas.sprites.values) {
      final img = images[FxAtlas.images[s.image]]!;
      expect(s.w, greaterThan(0), reason: s.name);
      expect(s.h, greaterThan(0), reason: s.name);
      expect(s.frames, greaterThan(0), reason: s.name);
      expect(s.columns, greaterThan(0), reason: s.name);
      expect(s.x + s.w * s.columns, lessThanOrEqualTo(img.width),
          reason: '${s.name} passa da largura');
      expect(s.y + s.h * s.rows, lessThanOrEqualTo(img.height),
          reason: '${s.name} passa da altura');
    }
  });

  test('frameRect avança e cicla frames', () {
    final s = FxAtlas.sprite('flame');
    expect(s.frames, 4);
    final r0 = s.frameRect(0);
    expect(s.frameRect(4), r0);
    final r3 = s.frameRect(3);
    expect(r3.left, r0.left + 3 * s.w);
  });

  test('frameRect reutiliza instâncias (sem alocar por frame)', () {
    final s = FxAtlas.sprite('flame');
    expect(identical(s.frameRect(0), s.frameRect(s.frames)), isTrue);
    expect(identical(s.frameRect(2), s.frameRect(2)), isTrue);
    expect(s.frameRect(0), isNot(same(s.frameRect(1))));
  });
}
