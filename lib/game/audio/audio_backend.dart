/// Abstração do backend de áudio.
///
/// O jogo fala apenas com esta interface. Em produção ela é implementada com
/// `audioplayers`; nos testes, um fake registra a ordem das chamadas sem
/// depender de plugins. Isso permite testar fade, prioridade, ducking e skip.
library;

import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';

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

class AudioplayersBackend implements AudioBackend {
  AudioPlayer? _bgm;
  AudioPlayer? _jingle;
  final List<AudioPlayer> _sfx = [];
  final List<Completer<void>> _sfxDone = [];
  Completer<void>? _jingleDone;
  StreamSubscription<void>? _jingleSub;
  Timer? _fade;
  int _bgmToken = 0;
  double _bgmVolume = 1.0;

  static String _path(String asset) =>
      asset.contains('/') ? asset : 'audio/$asset';

  @override
  Future<void> init({required int sfxVoices}) async {
    _bgm = AudioPlayer();
    _jingle = AudioPlayer();
    try {
      await _bgm!.setReleaseMode(ReleaseMode.loop);
      await _bgm!.setVolume(0.45);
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
    }
  }

  @override
  Future<void> preload(Iterable<String> assets) async {
    // `AssetSource` já usa o cache de assets do pacote. O aquecimento aqui
    // prepara a fonte no player de BGM e nos primeiros SFX, sem tocar nada.
    final list = assets.toList();
    if (list.isEmpty) return;
    try {
      final first = list.first;
      await _bgm?.setSource(AssetSource(_path(first)));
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
    final token = ++_bgmToken;
    _fade?.cancel();
    final player = _bgm;
    if (player == null) return;
    try {
      await player.stop();
      await player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      _bgmVolume = volume;
      await player.setVolume(volume);
      if (intro != null && intro.isNotEmpty) {
        await player.play(AssetSource(_path(intro)));
        // Espera a introdução acabar; se outra BGM começou, aborta.
        await player.onPlayerComplete.first;
        if (token != _bgmToken) return;
        await player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
        await player.play(AssetSource(_path(asset)));
        return;
      }
      await player.play(AssetSource(_path(asset)));
    } catch (_) {}
  }

  @override
  Future<void> stopBgm() async {
    _bgmToken++;
    _fade?.cancel();
    try {
      await _bgm?.stop();
    } catch (_) {}
  }

  @override
  Future<void> pauseBgm() async {
    try {
      await _bgm?.pause();
    } catch (_) {}
  }

  @override
  Future<void> resumeBgm() async {
    try {
      await _bgm?.resume();
    } catch (_) {}
  }

  @override
  Future<void> setBgmVolume(double volume) async {
    _bgmVolume = volume.clamp(0.0, 1.0);
    try {
      await _bgm?.setVolume(_bgmVolume);
    } catch (_) {}
  }

  @override
  Future<void> fadeBgmTo(double volume, int milliseconds) async {
    _fade?.cancel();
    final player = _bgm;
    if (player == null) return;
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
        await player.setVolume(_bgmVolume);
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
    if (!_sfxDone[voice].isCompleted) return;
    final done = Completer<void>();
    _sfxDone[voice] = done;
    try {
      await p.stop();
      await p.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      await p.setVolume(volume.clamp(0.0, 1.0));
      await p.play(AssetSource(_path(asset)));
      if (loop) return; // loops só terminam em stopSfx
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
    try {
      await _sfx[voice].stop();
    } catch (_) {}
    if (!_sfxDone[voice].isCompleted) _sfxDone[voice].complete();
  }

  @override
  Future<void> stopAllSfx() async {
    for (var i = 0; i < _sfx.length; i++) {
      await stopSfx(i);
    }
  }

  @override
  Future<void> playJingle(String asset, {required double volume}) async {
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
    _fade?.cancel();
    _jingleSub?.cancel();
    try {
      await _bgm?.dispose();
      await _jingle?.dispose();
      for (final p in _sfx) {
        await p.dispose();
      }
    } catch (_) {}
  }
}
