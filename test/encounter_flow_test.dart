import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/encounter_transition.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/world_game.dart';

class _FakeBackend implements AudioBackend {
  final List<String> log = [];

  @override
  Future<void> init({required int sfxVoices}) async => log.add('init');

  @override
  Future<void> preload(Iterable<String> assets) async {}

  @override
  Future<void> playBgm(String asset,
      {String? intro, required double volume, required bool loop}) async {
    log.add('bgm:$asset');
  }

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
      {required double volume, required bool loop}) async {
    log.add('sfx:$asset');
  }

  @override
  Future<void> stopSfx(int voice) async {}

  @override
  Future<void> stopAllSfx() async {}

  @override
  Future<void> playJingle(String asset, {required double volume}) async {
    log.add('jingle:$asset');
  }

  @override
  Future<void> stopJingle() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final _FakeBackend audio;

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    audio = _FakeBackend();
    await AudioService.instance.init(
      backend: audio,
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  setUp(() async {
    await Future<void>.delayed(Duration.zero);
    await AudioService.instance.stopAll();
    audio.log.clear();
  });

  GameController controller() {
    final c = GameController();
    c.state.team.add(Creature.create('bulbasaur', 12));
    return c;
  }

  test('encontro selvagem na Rota 1 usa BGM de batalha', () async {
    final c = controller();
    c.startWild(Maps.get('route_1'));
    await Future<void>.delayed(Duration.zero);

    expect(c.battle, isNotNull);
    expect(c.battle!.isTrainer, isFalse);
    expect(c.state.dexSeen, contains(c.battle!.enemyTeam.first.speciesId));
    expect(audio.log.any((e) => e.startsWith('bgm:bgm_battle_wild')), isTrue);
    c.dispose();
  });

  test('transição de encontro toca jingle e cry da criatura', () async {
    final c = controller();
    final game = RpgGame(c);
    var started = false;

    game.startEncounter('bulbasaur', () => started = true);
    await Future<void>.delayed(Duration.zero);

    expect(started, isFalse, reason: 'a batalha só começa após a transição');
    expect(audio.log, contains('sfx:sfx_encounter.ogg'));
    expect(audio.log, contains('sfx:cry_bulbasaur.ogg'));
    c.dispose();
  });

  test('transição de treinador toca o aviso de alerta', () async {
    final c = controller();
    final game = RpgGame(c);

    game.startEncounter(
      'pidgey',
      () {},
      kind: EncounterKind.leader,
    );
    await Future<void>.delayed(Duration.zero);

    expect(audio.log, contains('sfx:sfx_alert.ogg'));
    expect(audio.log, contains('sfx:sfx_encounter.ogg'));
    c.dispose();
  });

  test('batalha iniciada sem transição ainda toca BGM', () async {
    final c = controller();
    c.startWild(Maps.get('route_1'));
    await Future<void>.delayed(Duration.zero);
    final battle = c.battle;
    expect(battle, isA<Battle>());
    expect(audio.log.any((e) => e.startsWith('bgm:bgm_battle_wild')), isTrue);
    c.dispose();
  });
}
