/// Abstração do backend de áudio.
///
/// O jogo fala apenas com esta interface. Em produção ela é implementada com
/// `audioplayers`; nos testes, um fake registra a ordem das chamadas sem
/// depender de plugins. Isso permite testar fade, prioridade, ducking e skip.
library;

import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';

// Contrato único usado pelo jogo para tocar áudio.
abstract class AudioBackend {
  Future<void> init({required int sfxVoices});

  /// Pré-carrega fontes curtas (reduz latência do primeiro efeito).
  Future<void> preload(Iterable<String> assets) async {}

  Future<void> playBgm(
    String asset, {
    String? intro,
    required double volume,
    required bool loop,
  });

  Future<void> stopBgm();
  Future<void> pauseBgm();
  Future<void> resumeBgm();
  Future<void> setBgmVolume(double volume);
  Future<void> fadeBgmTo(double volume, int milliseconds);

  /// Toca um efeito na voz [voice]; o Future conclui quando o som termina.
  Future<void> playSfx(
    int voice,
    String asset, {
    required double volume,
    required bool loop,
  });

  Future<void> stopSfx(int voice);
  Future<void> stopAllSfx();

  /// Toca um jingle; conclui quando ele termina ou é interrompido.
  Future<void> playJingle(String asset, {required double volume});
  Future<void> stopJingle();

  Future<void> dispose();
}

// Implementação real baseada no pacote audioplayers.
class AudioplayersBackend implements AudioBackend {
  AudioPlayer? _bgmIntro;
  AudioPlayer? _bgmLoop;
  AudioPlayer? _jingle;
  final List<AudioPlayer> _sfx = [];
  final List<Completer<void>> _sfxDone = [];
  final List<int> _sfxToken = [];
  Completer<void>? _jingleDone;
  StreamSubscription<void>? _jingleSub;
  Timer? _fade;
  int _bgmToken = 0;
  double _bgmVolume = 1.0;

  // Completa caminhos relativos com a pasta audio.
  static String _path(String asset) =>
      asset.contains('/') ? asset : 'audio/$asset';

  @override
  Future<void> init({required int sfxVoices}) async {
    // Pede foco de áudio (Android/iOS) para pausar/abaixar outros apps.
    try {
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.gain).build(),
      );
    } catch (_) {}
    // Cria players fixos para BGM, jingle e efeitos.
    _bgmIntro = AudioPlayer();
    _bgmLoop = AudioPlayer();
    _jingle = AudioPlayer();
    try {
      await _bgmIntro!.setReleaseMode(ReleaseMode.stop);
      await _bgmLoop!.setReleaseMode(ReleaseMode.loop);
      await _bgmIntro!.setVolume(0.45);
      await _bgmLoop!.setVolume(0.45);
      await _jingle!.setReleaseMode(ReleaseMode.stop);
      await _jingle!.setVolume(0.55);
    } catch (_) {}
    for (var i = 0; i < sfxVoices; i++) {
      final p = AudioPlayer();
      try {
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setVolume(0.75);
        try {
          await p.setPlayerMode(PlayerMode.lowLatency);
        } catch (_) {
          // lowLatency só existe em algumas plataformas; cai no mediaPlayer.
        }
      } catch (_) {}
      _sfx.add(p);
      _sfxDone.add(Completer<void>()..complete());
      _sfxToken.add(0);
    }
  }

  @override
  Future<void> preload(Iterable<String> assets) async {
    // `AssetSource` já usa o cache de assets do pacote. O aquecimento aqui
    // prepara a fonte no player de loop e nos primeiros SFX, sem tocar nada.
    final list = assets.toList();
    if (list.isEmpty) return;
    // Aquece o loop e os primeiros canais de efeito.
    try {
      await _bgmLoop?.setSource(AssetSource(_path(list.first)));
    } catch (_) {}
    for (var i = 0; i < _sfx.length && i < list.length; i++) {
      try {
        await _sfx[i].setSource(AssetSource(_path(list[i])));
      } catch (_) {}
    }
  }

  @override
  Future<void> playBgm(
    String asset, {
    String? intro,
    required double volume,
    required bool loop,
  }) async {
    // Cancela fade anterior e troca a faixa em reprodução.
    final token = ++_bgmToken;
    _fade?.cancel();
    final introPlayer = _bgmIntro;
    final loopPlayer = _bgmLoop;
    if (loopPlayer == null) return;
    try {
      await loopPlayer.stop();
      await introPlayer?.stop();
      await loopPlayer
          .setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      _bgmVolume = volume;
      await loopPlayer.setVolume(volume);
      await introPlayer?.setVolume(volume);
      if (intro != null && intro.isNotEmpty && introPlayer != null) {
        // Pré-carrega o loop enquanto a introdução toca; ao terminar, o loop
        // começa do início sem reabrir o asset (emenda sem gap de carga).
        await loopPlayer.setSource(AssetSource(_path(asset)));
        await loopPlayer.setVolume(volume);
        await introPlayer.setReleaseMode(ReleaseMode.stop);
        await introPlayer.play(AssetSource(_path(intro)));
        await introPlayer.onPlayerComplete.first;
        if (token != _bgmToken) return;
        await loopPlayer.setVolume(_bgmVolume);
        await loopPlayer.resume();
        return;
      }
      await loopPlayer.play(AssetSource(_path(asset)));
    } catch (_) {}
  }

  @override
  Future<void> stopBgm() async {
    _bgmToken++;
    _fade?.cancel();
    try {
      await _bgmIntro?.stop();
      await _bgmLoop?.stop();
    } catch (_) {}
  }

  @override
  Future<void> pauseBgm() async {
    try {
      await _bgmIntro?.pause();
      await _bgmLoop?.pause();
    } catch (_) {}
  }

  @override
  Future<void> resumeBgm() async {
    try {
      await _bgmIntro?.resume();
      await _bgmLoop?.resume();
    } catch (_) {}
  }

  @override
  Future<void> setBgmVolume(double volume) async {
    _bgmVolume = volume.clamp(0.0, 1.0);
    try {
      await _bgmIntro?.setVolume(_bgmVolume);
      await _bgmLoop?.setVolume(_bgmVolume);
    } catch (_) {}
  }

  @override
  Future<void> fadeBgmTo(double volume, int milliseconds) async {
    // Interpola volume em passos de 16 milissegundos.
    _fade?.cancel();
    final introPlayer = _bgmIntro;
    final loopPlayer = _bgmLoop;
    if (loopPlayer == null) return;
    final current = _bgmVolume;
    final target = volume.clamp(0.0, 1.0);
    final steps = max(1, milliseconds ~/ 16);
    var i = 0;
    final completer = Completer<void>();
    _fade = Timer.periodic(const Duration(milliseconds: 16), (timer) async {
      i++;
      final t = (i / steps).clamp(0.0, 1.0);
      try {
        _bgmVolume = current + (target - current) * t;
        await introPlayer?.setVolume(_bgmVolume);
        await loopPlayer.setVolume(_bgmVolume);
      } catch (_) {}
      if (i >= steps) {
        timer.cancel();
        if (!completer.isCompleted) completer.complete();
      }
    });
    return completer.future;
  }

  @override
  Future<void> playSfx(
    int voice,
    String asset, {
    required double volume,
    required bool loop,
  }) async {
    if (voice < 0 || voice >= _sfx.length) return;
    final p = _sfx[voice];
    // Invalida reprodução anterior do mesmo canal.
    final token = ++_sfxToken[voice];
    final previous = _sfxDone[voice];
    final done = Completer<void>();
    _sfxDone[voice] = done;
    if (!previous.isCompleted) previous.complete();
    try {
      await p.stop();
      if (token != _sfxToken[voice]) return;
      await p.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      if (token != _sfxToken[voice]) return;
      await p.setVolume(volume.clamp(0.0, 1.0));
      if (token != _sfxToken[voice]) return;
      await p.play(AssetSource(_path(asset)));
      if (token != _sfxToken[voice]) return;
      if (loop) {
        await done.future;
        return;
      }
      await p.onPlayerComplete.first;
    } catch (_) {
      // mantém o som silencioso em plataformas sem áudio
    } finally {
      if (!done.isCompleted) done.complete();
    }
  }

  @override
  Future<void> stopSfx(int voice) async {
    if (voice < 0 || voice >= _sfx.length) return;
    _sfxToken[voice]++;
    final done = _sfxDone[voice];
    try {
      await _sfx[voice].stop();
    } catch (_) {}
    if (!done.isCompleted) done.complete();
  }

  @override
  Future<void> stopAllSfx() async {
    for (var i = 0; i < _sfx.length; i++) {
      await stopSfx(i);
    }
  }

  @override
  Future<void> playJingle(String asset, {required double volume}) async {
    // Toca jingle único e completa ao terminar.
    _jingleSub?.cancel();
    final done = Completer<void>();
    _jingleDone = done;
    _jingleSub = _jingle?.onPlayerComplete.listen((_) {
      if (!done.isCompleted) done.complete();
    });
    try {
      await _jingle?.stop();
      await _jingle?.setVolume(volume.clamp(0.0, 1.0));
      await _jingle?.play(AssetSource(_path(asset)));
    } catch (_) {
      if (!done.isCompleted) done.complete();
    }
    return done.future;
  }

  @override
  Future<void> stopJingle() async {
    try {
      await _jingle?.stop();
    } catch (_) {}
    if (_jingleDone != null && !_jingleDone!.isCompleted) {
      _jingleDone!.complete();
    }
  }

  @override
  Future<void> dispose() async {
    // Libera todos os players e cancela timers pendentes.
    _fade?.cancel();
    _jingleSub?.cancel();
    try {
      await _bgmIntro?.dispose();
      await _bgmLoop?.dispose();
      await _jingle?.dispose();
      for (final p in _sfx) {
        await p.dispose();
      }
    } catch (_) {}
  }
}
