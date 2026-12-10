import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';

/// Backend que conta vozes e loops sem tocar áudio real.
///
/// Também falha se o serviço pedir uma voz fora do pool, o que pegaria uma
/// contagem de canais quebrada ao longo do estresse.
class _SoakBackend implements AudioBackend {
  int initCalls = 0;
  int voices = 0;
  int bgmCalls = 0;
  int jingleCalls = 0;
  String? lastBgm;
  final Map<int, int> playsPerVoice = {};
  final Set<int> activeLoops = {};

  @override
  Future<void> init({required int sfxVoices}) async {
    initCalls++;
    voices = sfxVoices;
  }

  @override
  Future<void> preload(Iterable<String> assets) async {}

  @override
  Future<void> playBgm(
    String asset, {
    String? intro,
    required double volume,
    required bool loop,
  }) async {
    bgmCalls++;
    lastBgm = asset;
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
  Future<void> playSfx(
    int voice,
    String asset, {
    required double volume,
    required bool loop,
  }) async {
    if (voice < 0 || voice >= voices) {
      throw StateError('voz $voice fora do pool de $voices');
    }
    playsPerVoice[voice] = (playsPerVoice[voice] ?? 0) + 1;
    if (loop) activeLoops.add(voice);
  }

  @override
  Future<void> stopSfx(int voice) async {
    activeLoops.remove(voice);
  }

  @override
  Future<void> stopAllSfx() async {
    activeLoops.clear();
  }

  @override
  Future<void> playJingle(String asset, {required double volume}) async {
    jingleCalls++;
  }

  @override
  Future<void> stopJingle() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late final _SoakBackend audio;

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    audio = _SoakBackend();
    await AudioService.instance.init(
      backend: audio,
      loadPrefs: false,
    );
  });

  test('30 min de encontros não acumulam vozes, loops nem telas', () async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state.team
      ..clear()
      ..add(Creature.create('brasito', 60));
    final map = Maps.get('route1');

    // Cada encontro leva ~3 s no jogo; 600 ciclos ~ 30 min acelerados.
    const encounters = 600;
    for (var i = 0; i < encounters; i++) {
      ctrl.startWild(map);
      expect(ctrl.battle, isNotNull, reason: 'encontro $i não iniciou');
      expect(ctrl.screens.contains(AppScreen.battle), isTrue,
          reason: 'batalha fora da pilha em $i');

      await AudioService.instance.startLowHp();
      if (i.isEven) {
        await AudioService.instance.playAmbient('amb_battle_grass');
      }
      await AudioService.instance.skipDecorative();

      ctrl.finishBattle(BattleResult.win);
      await AudioService.instance.stopLowHp();
      await AudioService.instance.stopAmbient();
      // Deixa os microtasks de BGM/jingle/ducking concluírem.
      await Future<void>.delayed(Duration.zero);

      expect(ctrl.battle, isNull, reason: 'batalha vazou em $i');
      expect(ctrl.screens.contains(AppScreen.battle), isFalse,
          reason: 'tela de batalha vazou em $i');
      expect(ctrl.screens.screens, hasLength(1),
          reason: 'pilha de telas cresceu em $i');
      expect(AudioService.instance.lowHpActive, isFalse,
          reason: 'loop de HP baixo preso em $i');
    }

    await AudioService.instance.stopAll();
    await Future<void>.delayed(Duration.zero);

    expect(audio.initCalls, 1, reason: 'pool de áudio recriado');
    expect(audio.voices, 8);
    expect(audio.activeLoops, isEmpty, reason: 'loops de áudio vazaram');
    expect(audio.playsPerVoice.keys.every((v) => v >= 0 && v < 8), isTrue);
    expect(AudioService.instance.currentBgm, isNull);
    expect(audio.bgmCalls, greaterThan(encounters ~/ 2));
    expect(audio.jingleCalls, greaterThan(0));
  });
}
