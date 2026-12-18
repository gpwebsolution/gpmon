import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';

class _FakeBackend implements AudioBackend {
  @override
  Future<void> init({required int sfxVoices}) async {}

  @override
  Future<void> preload(Iterable<String> assets) async {}

  @override
  Future<void> playBgm(String asset,
      {String? intro, required double volume, required bool loop}) async {}

  @override
  Future<void> stopBgm() async {}

  @override
  Future<void> pauseBgm() async {}

  @override
  Future<void> resumeBgm() async {}

  @override
  Future<void> setBgmVolume(double value) async {}

  @override
  Future<void> fadeBgmTo(double value, int milliseconds) async {}

  @override
  Future<void> playSfx(int voice, String asset,
      {required double volume, required bool loop}) async {}

  @override
  Future<void> stopSfx(int voice) async {}

  @override
  Future<void> stopAllSfx() async {}

  @override
  Future<void> playJingle(String asset, {required double volume}) async {}

  @override
  Future<void> stopJingle() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await AudioService.instance.init(
      backend: _FakeBackend(),
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  test('encontro estático inicia batalha e marca a flag ao vencer', () {
    final map = Maps.get('power_plant');
    final npc = map.npcs.firstWhere(
      (n) => n.properties['staticSpecies'] is String,
    );
    final species = npc.properties['staticSpecies'] as String;
    final level = (npc.properties['staticLevel'] as num).toInt();

    final c = GameController();
    c.state.mapId = map.id;
    c.state.team.add(Creature.create('bulbasaur', 20));

    c.interactNpc(npc);
    expect(c.battle, isNotNull);
    expect(c.battle!.enemyTeam.first.speciesId, species);
    expect(c.battle!.enemyTeam.first.level, level);

    c.finishBattle(BattleResult.win);
    expect(c.state.flags, contains('static:${npc.id}'));
    expect(c.battle, isNull);
    c.dispose();
  });

  test('Snorlax exige a Poké Flauta, acorda e luta no nível 30', () {
    final npc = Maps.get('route_12')
        .npcs
        .firstWhere((n) => n.properties['originalSprite'] == 'SPRITE_SNORLAX');

    final c = GameController();
    addTearDown(c.dispose);
    c.state.mapId = 'route_12';
    c.state.team.add(Creature.create('bulbasaur', 20));

    c.interactNpc(npc);
    expect(c.battle, isNull);
    expect(c.dialog!.pages.first, contains('dorminhoco'));
    c.closeDialog(0);

    c.state.addItem('poke_flute', 1);
    c.interactNpc(npc);
    expect(c.dialog!.pages.first, contains('POKé FLAUTA'));
    c.closeDialog(0);

    expect(c.battle, isNotNull);
    expect(c.battle!.enemyTeam.first.speciesId, 'snorlax');
    expect(c.battle!.enemyTeam.first.level, 30);

    c.finishBattle(BattleResult.win);
    expect(c.state.flags, contains('static:${npc.id}'));
    expect(c.dialog!.pages.first, contains('foi embora'));
  });

  test('fantasma da Torre Pokémon exige Silph Scope e revela Marowak', () {
    final npc = Maps.get('pokemon_tower_7f')
        .npcs
        .firstWhere((n) => n.properties['originalSprite'] == 'SPRITE_GHOST');

    final c = GameController();
    addTearDown(c.dispose);
    c.state.mapId = 'pokemon_tower_7f';
    c.state.team.add(Creature.create('bulbasaur', 20));

    c.interactNpc(npc);
    expect(c.battle, isNull);
    expect(c.dialog!.pages.first, contains('FANTASMA'));
    c.closeDialog(0);

    c.state.addItem('silph_scope', 1);
    c.interactNpc(npc);
    expect(c.battle, isNull);
    expect(c.dialog!.pages.first, contains('SILFOSCÓPIO'));
    c.closeDialog(0);

    expect(c.battle, isNotNull);
    expect(c.battle!.enemyTeam.first.speciesId, 'marowak');
    expect(c.battle!.enemyTeam.first.level, 30);

    c.finishBattle(BattleResult.win);
    expect(c.state.flags, contains('static:${npc.id}'));
    c.interactNpc(npc);
    expect(c.dialog!.pages.first, contains('partiu em paz'));
  });

  test('Mew é evento pós-Hall da Fama, nível 5 e flag única event_mew', () {
    final map = Maps.get('pokemon_mansion_3f');
    final npc = map.npcs.firstWhere(
      (n) => n.properties['staticSpecies'] == 'mew',
    );
    expect(npc.properties['staticLevel'], 5);
    expect(npc.properties['postgameOnly'], isTrue);
    expect(npc.properties['eventFlag'], 'event_mew');

    final c = GameController();
    addTearDown(c.dispose);
    c.state.mapId = map.id;
    c.state.team.add(Creature.create('bulbasaur', 20));

    // Antes do Hall da Fama o evento não inicia.
    c.interactNpc(npc);
    expect(c.battle, isNull);
    expect(c.dialog, isNotNull);
    expect(c.dialog!.pages.single, contains('Hall da Fama'));
    c.closeDialog(0);
    expect(c.state.flags, isNot(contains('event_mew')));

    // Depois do Hall da Fama o encontro estático começa no nível 5.
    c.state.hallOfFame.add({'name': 'A'});
    c.interactNpc(npc);
    expect(c.battle, isNotNull);
    expect(c.battle!.enemyTeam.single.speciesId, 'mew');
    expect(c.battle!.enemyTeam.single.level, 5);

    c.finishBattle(BattleResult.win);
    expect(c.state.flags, contains('event_mew'));
    expect(c.state.flags, contains('static:event_mew'));
    c.interactNpc(npc);
    expect(c.battle, isNull);
  });

  test('capturar Mew marca event_mew e some do mapa (evento único)', () {
    final map = Maps.get('pokemon_mansion_3f');
    final npc = map.npcs.firstWhere(
      (n) => n.properties['staticSpecies'] == 'mew',
    );
    final c = GameController();
    addTearDown(c.dispose);
    c.state.mapId = map.id;
    c.state.team.add(Creature.create('bulbasaur', 20));
    c.state.hallOfFame.add({'name': 'A'});

    c.interactNpc(npc);
    final battle = c.battle!;
    battle.captured = battle.enemyTeam.first;
    c.finishBattle(BattleResult.caught);

    expect(c.state.flags, contains('event_mew'));
    expect(c.state.flags, contains('static:event_mew'));
    expect(c.state.team.any((p) => p.speciesId == 'mew'), isTrue);
    c.closeDialog(0);

    c.interactNpc(npc);
    expect(c.battle, isNull);
  });
}
