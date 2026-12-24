import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';

class FakeAudioBackend implements AudioBackend {
  final List<String> log = [];
  final List<double> bgmFades = [];
  final Map<int, Completer<void>> sfx = {};
  Completer<void>? jingle;
  bool autoCompleteSfx = false;
  bool autoCompleteJingle = true;
  double volume = 1;
  int voices = 0;

  @override
  Future<void> init({required int sfxVoices}) async {
    voices = sfxVoices;
    log.add('init:$sfxVoices');
  }

  @override
  Future<void> preload(Iterable<String> assets) async {
    log.add('preload:${assets.length}');
  }

  @override
  Future<void> playBgm(String asset,
      {String? intro, required double volume, required bool loop}) async {
    log.add('bgm:$asset:intro=${intro ?? '-'}:loop=$loop');
  }

  @override
  Future<void> stopBgm() async => log.add('bgm:stop');

  @override
  Future<void> pauseBgm() async => log.add('bgm:pause');

  @override
  Future<void> resumeBgm() async => log.add('bgm:resume');

  @override
  Future<void> setBgmVolume(double value) async {
    volume = value;
    log.add('bgm:vol:${value.toStringAsFixed(2)}');
  }

  @override
  Future<void> fadeBgmTo(double value, int milliseconds) async {
    bgmFades.add(value);
    volume = value;
    log.add('bgm:fade:${value.toStringAsFixed(2)}');
  }

  @override
  Future<void> playSfx(int voice, String asset,
      {required double volume, required bool loop}) async {
    log.add('sfx:$voice:$asset:loop=$loop:vol=${volume.toStringAsFixed(3)}');
    if (autoCompleteSfx) return;
    final c = Completer<void>();
    sfx[voice] = c;
    return c.future;
  }

  void completeSfx(int voice) {
    final c = sfx.remove(voice);
    if (c != null && !c.isCompleted) c.complete();
  }

  @override
  Future<void> stopSfx(int voice) async {
    log.add('sfx:stop:$voice');
    completeSfx(voice);
  }

  @override
  Future<void> stopAllSfx() async => log.add('sfx:stopAll');

  @override
  Future<void> playJingle(String asset, {required double volume}) async {
    log.add('jingle:$asset:vol=${volume.toStringAsFixed(3)}');
    if (autoCompleteJingle) return;
    jingle = Completer<void>();
    return jingle!.future;
  }

  @override
  Future<void> stopJingle() async {
    log.add('jingle:stop');
    if (jingle != null && !jingle!.isCompleted) jingle!.complete();
  }

  @override
  Future<void> dispose() async => log.add('dispose');
}

class DelayedStopBackend extends FakeAudioBackend {
  final Map<int, List<Completer<void>>> calls = {};

  @override
  Future<void> playSfx(int voice, String asset,
      {required double volume, required bool loop}) async {
    log.add('sfx:$voice:$asset:loop=$loop:vol=${volume.toStringAsFixed(3)}');
    final list = calls.putIfAbsent(voice, () => []);
    final completer = Completer<void>();
    list.add(completer);
    return completer.future;
  }

  @override
  Future<void> stopSfx(int voice) async {
    log.add('sfx:stop:$voice');
  }

  void completeCall(int voice, int index) {
    final completer = calls[voice]![index];
    if (!completer.isCompleted) completer.complete();
  }
}

AudioManifest manifest() => const AudioManifest({
      'bgm_a': AudioEntry(
          id: 'bgm_a',
          asset: 'bgm_a.wav',
          kind: AudioKind.bgm,
          loop: true,
          volume: 1),
      'bgm_b': AudioEntry(
          id: 'bgm_b',
          asset: 'bgm_b.wav',
          kind: AudioKind.bgm,
          loop: true,
          volume: 1),
      'bgm_c': AudioEntry(
          id: 'bgm_c',
          asset: 'bgm_c_loop.wav',
          intro: 'bgm_c_intro.wav',
          kind: AudioKind.bgm,
          loop: true,
          volume: 1),
      'bgm_once': AudioEntry(
          id: 'bgm_once',
          asset: 'bgm_once.wav',
          kind: AudioKind.bgm,
          loop: false,
          volume: 1),
      'jingle_win': AudioEntry(
          id: 'jingle_win',
          asset: 'jingle_win.wav',
          kind: AudioKind.jingle,
          priority: 70),
      'sfx_low': AudioEntry(
          id: 'sfx_low',
          asset: 'sfx_low.wav',
          kind: AudioKind.sfx,
          priority: 10),
      'sfx_high': AudioEntry(
          id: 'sfx_high',
          asset: 'sfx_high.wav',
          kind: AudioKind.sfx,
          priority: 90),
      'sfx_low_hp': AudioEntry(
          id: 'sfx_low_hp',
          asset: 'sfx_low_hp.wav',
          kind: AudioKind.sfx,
          loop: true,
          priority: 65),
      'amb_water': AudioEntry(
          id: 'amb_water',
          asset: 'amb_water.wav',
          kind: AudioKind.bgm,
          loop: true,
          volume: 1),
      'cry_bulbasaur': AudioEntry(
          id: 'cry_bulbasaur',
          asset: 'cry_bulbasaur.wav',
          kind: AudioKind.cry,
          priority: 90),
    });

AudioService service(FakeAudioBackend fake) =>
    AudioService(backend: fake, manifest: manifest());

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('inicializa pool >= 8 e usa ids do manifesto', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false, voices: 8);
    expect(fake.voices, 8);
    await svc.playBgm('bgm_a.wav');
    expect(fake.log, contains('bgm:bgm_a.wav:intro=-:loop=true'));
    await svc.sfx('sfx_low');
    expect(fake.log.any((e) => e.contains('sfx_low.wav')), isTrue);
  });

  test('prioridade: som baixo não rouba canal de som alto', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    for (var i = 0; i < 8; i++) {
      await svc.sfx('sfx_high');
      await Future<void>.delayed(Duration.zero);
    }
    final before = fake.log.where((e) => e.contains('sfx_high.wav')).length;
    await svc.sfx('sfx_low');
    await Future<void>.delayed(Duration.zero);
    final after = fake.log.where((e) => e.contains('sfx_high.wav')).length;
    expect(after, before);
    expect(fake.log.any((e) => e.contains('sfx_low.wav')), isFalse);
  });

  test('prioridade: som alto rouba canal de som baixo', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    for (var i = 0; i < 8; i++) {
      await svc.sfx('sfx_low');
      await Future<void>.delayed(Duration.zero);
    }
    await svc.sfx('sfx_high');
    await Future<void>.delayed(Duration.zero);
    expect(fake.log.any((e) => e.contains('sfx_high.wav')), isTrue);
    expect(fake.log.any((e) => e.startsWith('sfx:stop:')), isTrue);
  });

  test('skipDecorative corta decorativo e mantém prioridade alta', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.sfx('sfx_low');
    await svc.sfx('sfx_high');
    await Future<void>.delayed(Duration.zero);
    final stops = fake.log.where((e) => e.startsWith('sfx:stop:')).length;
    await svc.skipDecorative();
    final newStops = fake.log.where((e) => e.startsWith('sfx:stop:')).length;
    expect(newStops, greaterThan(stops));
  });

  test('ambiência toca em loop no canal reservado e para', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.playAmbient('amb_water');
    await Future<void>.delayed(Duration.zero);
    expect(fake.log.any((e) => e.contains('amb_water.wav:loop=true')), isTrue);
    final plays = fake.log.where((e) => e.contains('amb_water.wav')).length;
    await svc.playAmbient('amb_water');
    await Future<void>.delayed(Duration.zero);
    expect(fake.log.where((e) => e.contains('amb_water.wav')).length, plays);
    await svc.stopAmbient();
    expect(fake.log.any((e) => e.startsWith('sfx:stop:')), isTrue);
  });

  test('jingle faz ducking e retoma BGM', () async {
    final fake = FakeAudioBackend()..autoCompleteJingle = false;
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.playBgm('bgm_a');
    final future = svc.playJingle('jingle_win', thenBgm: 'bgm_b');
    await Future<void>.delayed(Duration.zero);
    expect(fake.bgmFades.any((v) => v < 0.2), isTrue);
    fake.jingle!.complete();
    await future;
    await Future<void>.delayed(Duration.zero);
    expect(fake.log.any((e) => e.contains('bgm_b.wav')), isTrue);
    expect(fake.bgmFades.last, greaterThan(0.2));
  });

  test('cry faz ducking curto e restaura o volume do slider', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.setVolumes(master: 0.5, bgm: 0.4);
    await svc.playBgm('bgm_a');
    await Future<void>.delayed(Duration.zero);
    fake.bgmFades.clear();
    await svc.cry('bulbasaur');
    await Future<void>.delayed(const Duration(milliseconds: 220));
    expect(fake.bgmFades.any((v) => v < 0.2 * 0.6), isTrue);
    expect(fake.bgmFades.last, closeTo(0.2, 0.001));
    expect(fake.log.any((e) => e == 'bgm:stop'), isFalse);
  });

  test('crítico, desmaio e esfera bloqueada fazem ducking', () async {
    for (final id in ['sfx_crit', 'sfx_faint', 'sfx_ball_break']) {
      final fake = FakeAudioBackend();
      final svc = service(fake);
      await svc.init(loadPrefs: false);
      await svc.playBgm('bgm_a');
      await Future<void>.delayed(Duration.zero);
      fake.bgmFades.clear();
      await svc.sfx(id);
      await Future<void>.delayed(const Duration(milliseconds: 220));
      expect(fake.bgmFades.any((v) => v < 0.55 * 0.6), isTrue, reason: id);
      expect(fake.bgmFades.last, closeTo(0.55, 0.001), reason: id);
    }
  });

  test('cries seguidos não acumulam ducking', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.playBgm('bgm_a');
    await Future<void>.delayed(Duration.zero);
    fake.bgmFades.clear();
    await svc.cry('bulbasaur');
    await svc.cry('bulbasaur');
    await Future<void>.delayed(const Duration(milliseconds: 220));
    expect(fake.bgmFades.every((v) => v >= 0.55 * 0.49), isTrue);
    expect(fake.bgmFades.last, closeTo(0.55, 0.001));
  });

  test('mute desliga o ducking de cry', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.playBgm('bgm_a');
    await svc.setMuted(true);
    fake.bgmFades.clear();
    await svc.cry('bulbasaur');
    await Future<void>.delayed(const Duration(milliseconds: 220));
    expect(fake.bgmFades, isEmpty);
  });

  test('mute zera SFX e BGM, e retoma a BGM ao desmutar', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.playBgm('bgm_a');
    await svc.setMuted(true);
    final count = fake.log.length;
    await svc.sfx('sfx_high');
    expect(fake.log.length, count);
    await svc.setMuted(false);
    expect(fake.log.any((e) => e.contains('bgm_a.wav')), isTrue);
  });

  test('volumes separados alimentam a BGM', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.setVolumes(master: 0.5, bgm: 0.4, sfx: 0.9);
    expect(svc.masterVolume, 0.5);
    await svc.playBgm('bgm_a');
    await Future<void>.delayed(Duration.zero);
    expect(fake.bgmFades.last, closeTo(0.5 * 0.4, 0.001));
  });

  test('trilha com intro entrega intro e loop ao backend', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.playBgm('bgm_c');
    expect(fake.log,
        contains('bgm:bgm_c_loop.wav:intro=bgm_c_intro.wav:loop=true'));
  });

  test('lifecycle pausa e retoma a trilha', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.onLifecycleChanged(AppLifecycleState.paused);
    expect(fake.log, contains('bgm:pause'));
    await svc.onLifecycleChanged(AppLifecycleState.resumed);
    expect(fake.log, contains('bgm:resume'));
  });

  test('HP baixo usa voz reservada em loop e para ao curar', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.startLowHp();
    expect(svc.lowHpActive, isTrue);
    expect(
        fake.log
            .any((e) => e.contains('sfx_low_hp') && e.contains('loop=true')),
        isTrue);
    await svc.stopLowHp();
    expect(svc.lowHpActive, isFalse);
    expect(fake.log.any((e) => e.startsWith('sfx:stop:7')), isTrue);
  });

  test('cry usa o id procedural da espécie', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.cry('bulbasaur');
    expect(fake.log.any((e) => e.contains('cry_bulbasaur.wav')), isTrue);
  });

  test('loudness por grupo: cry > sfx > jingle > ambiente', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.setVolumes(master: 1, bgm: 1, sfx: 0.5);
    await svc.sfx('sfx_high');
    await svc.cry('bulbasaur');
    await svc.playJingle('jingle_win');
    await svc.playAmbient('amb_water');
    await Future<void>.delayed(Duration.zero);
    double volumeOf(String needle) {
      final line = fake.log.firstWhere((e) => e.contains(needle));
      return double.parse(line.split('vol=').last);
    }

    final sfx = volumeOf('sfx_high.wav');
    final cry = volumeOf('cry_bulbasaur.wav');
    final jingle = volumeOf('jingle_win.wav');
    final ambient = volumeOf('amb_water.wav');
    expect(cry, greaterThan(sfx));
    expect(sfx, greaterThan(jingle));
    expect(jingle, greaterThan(ambient));
    expect(ambient, closeTo(0.5 * 0.35, 0.001));
  });

  test('fade de área faz fade-out antes do fade-in e ignora mesma trilha',
      () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.playBgm('bgm_a');
    await Future<void>.delayed(Duration.zero);
    fake.bgmFades.clear();

    await svc.playBgm('bgm_b', fadeMs: 260, crossfade: true);
    await Future<void>.delayed(Duration.zero);
    expect(fake.bgmFades.first, 0);
    expect(fake.bgmFades.last, closeTo(0.55, 0.001));

    final count = fake.bgmFades.length;
    await svc.playBgm('bgm_b', fadeMs: 260, crossfade: true);
    await Future<void>.delayed(Duration.zero);
    expect(fake.bgmFades.length, count);
  });

  test('playBgm comum não antecipa fade-out de área', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.playBgm('bgm_a');
    fake.bgmFades.clear();
    await svc.playBgm('bgm_b');
    await Future<void>.delayed(Duration.zero);
    expect(fake.bgmFades.first, closeTo(0.55, 0.001));
  });

  test('BGM one-shot respeita loop=false também ao retomar de jingle',
      () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    await svc.playBgm('bgm_once');
    expect(fake.log, contains('bgm:bgm_once.wav:intro=-:loop=false'));
    await svc.playJingle('jingle_win', thenBgm: 'bgm_once');
    final plays = fake.log
        .where(
            (e) => e.contains('bgm:bgm_once.wav') && e.contains('loop=false'))
        .length;
    expect(plays, 2);
  });

  test('voz comum no canal reservado é liberada ao concluir', () async {
    final fake = FakeAudioBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    for (var i = 0; i < 8; i++) {
      await svc.sfx('sfx_low');
      await Future<void>.delayed(Duration.zero);
    }
    fake.completeSfx(7);
    await Future<void>.delayed(Duration.zero);
    await svc.sfx('sfx_low');
    await Future<void>.delayed(Duration.zero);
    expect(fake.log.where((e) => e.startsWith('sfx:stop:')), isEmpty);
    expect(fake.log.where((e) => e.startsWith('sfx:7:sfx_low.wav')).length, 2);
  });

  test('conclusão atrasada de voz roubada não libera o som novo', () async {
    final fake = DelayedStopBackend();
    final svc = service(fake);
    await svc.init(loadPrefs: false);
    for (var i = 0; i < 8; i++) {
      await svc.sfx('sfx_low');
      await Future<void>.delayed(Duration.zero);
    }
    await svc.sfx('sfx_high');
    await Future<void>.delayed(Duration.zero);
    final playsBefore =
        fake.log.where((e) => e.contains('sfx_high.wav')).length;
    expect(playsBefore, 1);
    fake.completeCall(7, 0);
    await Future<void>.delayed(Duration.zero);
    await svc.sfx('sfx_low');
    await Future<void>.delayed(Duration.zero);
    final last = fake.log.lastWhere((e) => e.startsWith('sfx:'));
    expect(last, startsWith('sfx:6:sfx_low.wav'));
  });
}
