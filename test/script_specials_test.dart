import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/script/scripts.dart';

class _SilentBackend implements AudioBackend {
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

GameController _controller(String mapId) {
  final c = GameController();
  c.state.mapId = mapId;
  c.state.team.add(Creature.create('bulbasaur', 80));
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await Scripts.load();
    await AudioService.instance.init(
      backend: _SilentBackend(),
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  test('WardensHouse escolhe vitrine pelo textId atual', () async {
    final c = _controller('wardens_house');
    addTearDown(c.dispose);
    final left = c.runScript(
      'gen1_wardenshousedisplaytext',
      textId: 'TEXT_WARDENSHOUSE_DISPLAY_LEFT',
    );
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('Fotos de Pokémon'));
    expect(c.currentTextId, 'TEXT_WARDENSHOUSE_DISPLAY_LEFT');
    c.closeDialog(0);
    await left;
    expect(c.currentTextId, isEmpty);

    final right = c.runScript(
      'gen1_wardenshousedisplaytext',
      textId: 'TEXT_WARDENSHOUSE_DISPLAY_RIGHT',
    );
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('Produtos Pokémon'));
    c.closeDialog(0);
    await right;
  });

  test('placa de fósseis mostra a espécie e abre a Pokédex nela', () async {
    final c = _controller('fuchsia_city');
    addTearDown(c.dispose);
    c.state.flags.add('event_got_dome_fossil');

    final run = c.runScript('gen1_fuchsiacityfossilsigntext');
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('OMANYTE'));
    c.closeDialog(0);
    await run;

    expect(c.dexOpen, isTrue);
    expect(c.dexInitialSpecies, 'omanyte');
    c.closeDex();
  });

  test('Game Designer exige 150 espécies e mostra o diploma', () async {
    final c = _controller('celadon_mansion_3f');
    addTearDown(c.dispose);

    final early = c.runScript('gen1_celadonmansion3fgamedesignertext');
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('Completar sua'));
    c.closeDialog(0);
    await early;
    expect(c.dialog, isNull);

    c.state.dexOwned.addAll(Data.species.keys.take(150));
    final full = c.runScript('gen1_celadonmansion3fgamedesignertext');
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('completou'));
    c.closeDialog(0);
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('CERTIFICADO GPMON'));
    expect(c.dialog!.pages.join('\n'), contains('registrou 150'));
    c.closeDialog(0);
    await full;
  });

  test('Badge House lista as oito insígnias e fecha com B', () async {
    final c = _controller('cerulean_badge_house');
    addTearDown(c.dispose);

    final run = c.runScript('gen1_ceruleanbadgehousemiddleagedmantext');
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('INSÍGNIAS'));
    c.closeDialog(0);

    await pumpEventQueue();
    expect(c.dialog!.choices, [
      'Rocha',
      'Onda',
      'Brasa',
      'Folha',
      'Faísca',
      'Vento',
      'Gelo',
      'Liga',
    ]);
    c.closeDialog(1);

    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('obedecer'));
    c.closeDialog(0);

    await pumpEventQueue();
    expect(c.dialog!.choices, hasLength(8));
    c.closeDialog(-1);

    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('me visitar'));
    c.closeDialog(0);
    await run;
  });

  test('Guia do Ginásio de Vermilion usa o bit da insígnia', () async {
    final c = _controller('vermilion_gym');
    addTearDown(c.dispose);

    final first = c.runScript('gen1_vermiliongymgymguidetext');
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('TEN. SURGE'));
    c.closeDialog(0);
    await first;

    c.state.setBadge(2);
    final second = c.runScript('gen1_vermiliongymgymguidetext');
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('eletrizante'));
    c.closeDialog(0);
    await second;
  });

  test('Blaine luta, concede insígnia/TM e grava as flags uma vez', () async {
    final c = _controller('cinnabar_gym');
    addTearDown(c.dispose);
    final npc = Maps.get('cinnabar_gym').npcs.firstWhere(
          (n) => n.properties['textId'] == 'TEXT_CINNABARGYM_BLAINE',
        );

    c.startTrainer(npc);
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('BLAINE'));
    c.closeDialog(0);
    await pumpEventQueue();
    expect(c.battle, isNotNull);

    c.finishBattle(BattleResult.win);
    expect(c.state.hasBadge(6), isTrue);
    expect(c.state.itemCount('tm38'), 1);

    final post = <String>[];
    for (var i = 0; i < 20; i++) {
      await pumpEventQueue();
      final d = c.dialog;
      if (d != null) {
        post.add(d.pages.join('\n'));
        c.closeDialog(0);
        continue;
      }
      if (c.state.flags.contains('event_beat_blaine')) break;
    }
    expect(post.join('\n'), contains('INSÍGNIA VULCÃO'));
    expect(post.join('\n'), contains('MT38'));

    expect(c.state.flags, contains('beat:trainer_cinnabar_gym_3_3'));
    expect(c.state.flags, contains('event_beat_blaine'));
    expect(c.state.flags, contains('event_got_tm38'));

    final again = c.runScript(
      'gen1_cinnabargymblainetext',
      textId: 'TEXT_CINNABARGYM_BLAINE',
    );
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('EXPLOSÃO DE FOGO'));
    c.closeDialog(0);
    await again;
    expect(c.state.hasBadge(6), isTrue);
    expect(c.state.itemCount('tm38'), 1);
  });

  test('Super Nerd de Cinnabar grava treinador e portão fiéis', () async {
    final c = _controller('cinnabar_gym');
    addTearDown(c.dispose);

    final run = c.runScript(
      'gen1_cinnabargymsupernerd2',
      textId: 'TEXT_CINNABARGYM_SUPER_NERD2',
    );
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('treinador honrado'));
    c.closeDialog(0);
    await pumpEventQueue();
    expect(c.battle, isNotNull);
    c.finishBattle(BattleResult.win);
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('roubar Pokémon'));
    c.closeDialog(0);
    await run;

    expect(c.state.flags, contains('beat:trainer_cinnabar_gym_17_8'));
    expect(c.state.flags, contains('event_beat_cinnabar_gym_trainer_1'));
    expect(c.state.flags, contains('EVENT_CINNABAR_GYM_GATE1_UNLOCKED'));

    final map = Maps.get('cinnabar_gym');
    expect(map.gymGates.map((g) => g.index), contains(1));
    expect(() => map.applyGymGates(c.state.flags), returnsNormally);
  });

  test('binóculos da Rota 11 mudam depois de vencer o Snorlax', () async {
    final c = _controller('route_11_gate_2f');
    addTearDown(c.dispose);
    c.state.dir = Dir.up.index;

    final before = c.runScript('gen1_route11gate2fleftbinocularstext');
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('enorme'));
    c.closeDialog(0);
    await before;

    c.state.flags.add('event_beat_route12_snorlax');
    final after = c.runScript('gen1_route11gate2fleftbinocularstext');
    await pumpEventQueue();
    expect(c.dialog!.pages.join('\n'), contains('vista'));
    c.closeDialog(0);
    await after;
  });

  test('diálogos resolvem tokens de jogador, rival, Pokémon e nível', () {
    final c = _controller('pallet_town');
    addTearDown(c.dispose);
    c.state
      ..playerName = 'ASH'
      ..rivalName = 'GARY';

    c.showDialog([
      '<PLAYER> venceu <RIVAL> com <PKMN> e <PK><MN> no <nivel>30!',
    ]);
    expect(
      c.dialog!.pages,
      ['ASH venceu GARY com POKéMON e POKéMON no Nv30!'],
    );
    c.closeDialog(0);
  });

  test('vitória sobre o rival campeão mostra Carvalho antes do Hall', () async {
    final c = _controller('champions_room');
    c.state
      ..playerName = 'ASH'
      ..rivalName = 'GARY';
    addTearDown(() {
      if (c.endingOpen) c.closeEnding();
      c.dispose();
    });

    final run = c.runScript('gen1_championsroomrival');
    await pumpEventQueue();
    expect(c.dialog, isNotNull);
    c.closeDialog(0);
    await pumpEventQueue();
    expect(c.battle, isNotNull);

    c.finishBattle(BattleResult.win);
    expect(c.state.flags, contains('ending'));
    await pumpEventQueue();
    expect(c.dialog, isNotNull);
    expect(c.dialog!.pages.join('\n'), contains('CARVALHO: Então'));
    expect(c.dialog!.pages.join('\n'), contains('ASH, você'));
    c.closeDialog(0);
    await run;
    await pumpEventQueue();
    expect(c.endingOpen, isTrue);
    expect(c.screens.top, AppScreen.hallOfFame);
  });
}
