import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/move_anims.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var knownSfx = <String>{};
  const explicit = {'fire', 'water', 'grass', 'poison', 'ice'};
  const statusFamilies = {
    'status',
    'status_up',
    'status_down',
    'status_heal',
    'status_sleep',
    'status_poison',
    'status_paralyze',
    'status_confuse',
  };

  setUpAll(() async {
    await Data.loadGen1();
    await FxAtlas.load();
    final manifest = await AudioManifest.load();
    knownSfx = manifest.entries.keys.toSet();
    await MoveAnims.load(knownSfx: knownSfx);
  });

  test('todo golpe da Gen 1 tem animação dentro dos limites', () {
    expect(Data.moves.length, 165);
    for (final move in Data.moves.values) {
      expect(move.anim, isNotEmpty, reason: move.id);
      final anim = MoveAnims.forMove(move);
      expect(anim.frames, inInclusiveRange(1, 60), reason: move.id);
      expect(anim.impactAt, inInclusiveRange(0.0, 1.0), reason: move.id);
      expect(FxAtlas.maybe(anim.impactSprite), isNotNull,
          reason: '${move.id}: ${anim.impactSprite}');
      if (anim.projectile != null) {
        expect(FxAtlas.maybe(anim.projectile!), isNotNull,
            reason: '${move.id}: ${anim.projectile}');
      }
    }
  });

  test('todo golpe toca um SFX existente no manifesto', () {
    for (final move in Data.moves.values) {
      final anim = MoveAnims.forMove(move);
      final sfx = anim.atoms.where((a) => a.kind == 'sfx' && a.frame == 0);
      expect(sfx, isNotEmpty, reason: move.id);
      expect(knownSfx, contains(sfx.first.sfx), reason: move.id);
      for (final atom in anim.atoms) {
        expect(atom.frame, inInclusiveRange(0, anim.frames), reason: move.id);
      }
    }
  });

  test('categoria da animação segue tipo/categoria do golpe', () {
    for (final move in Data.moves.values) {
      if (move.power == 0) {
        expect(statusFamilies, contains(move.anim), reason: move.id);
      } else if (explicit.contains(move.type.name)) {
        expect(move.anim, move.type.name, reason: move.id);
      } else if (move.type.name == 'normal') {
        expect(move.anim, 'contact', reason: move.id);
      } else {
        expect(move.anim, move.type.name, reason: move.id);
      }
    }
  });

  test('golpes de status usam a subfamília do efeito', () {
    expect(Data.moves['sing']!.anim, 'status_sleep');
    expect(Data.moves['spore']!.anim, 'status_sleep');
    expect(Data.moves['toxic']!.anim, 'status_poison');
    expect(Data.moves['thunder_wave']!.anim, 'status_paralyze');
    expect(Data.moves['supersonic']!.anim, 'status_confuse');
    expect(Data.moves['recover']!.anim, 'status_heal');
    expect(Data.moves['swords_dance']!.anim, 'status_up');
    expect(Data.moves['growl']!.anim, 'status_down');
    expect(Data.moves['light_screen']!.anim, 'status');

    expect(MoveAnims.forMove(Data.moves['sing']!).impactSprite, 'zzz_mid');
    expect(MoveAnims.forMove(Data.moves['swords_dance']!).impactSprite,
        'arrow_up_l');
    expect(
        MoveAnims.forMove(Data.moves['growl']!).impactSprite, 'arrow_down_l');
    expect(
        MoveAnims.forMove(Data.moves['recover']!).impactSprite, 'heal_shine');
    expect(MoveAnims.forMove(Data.moves['confuse_ray']!).impactSprite,
        'confuse_star');
  });

  test('golpes especiais deixam de cair em contact', () {
    expect(Data.moves['ember']!.anim, 'fire');
    expect(MoveAnims.forMove(Data.moves['ember']!).projectile, 'flame');
    expect(Data.moves['water_gun']!.anim, 'water');
    expect(MoveAnims.forMove(Data.moves['water_gun']!).projectile, 'drop');
    expect(Data.moves['thundershock']!.anim, 'electric');
    expect(Data.moves['growl']!.anim, 'status_down');
    expect(Data.moves['tackle']!.anim, 'contact');

    final contact = Data.moves.values.where((m) => m.anim == 'contact').length;
    expect(contact, lessThan(Data.moves.length ~/ 2));
  });
}
