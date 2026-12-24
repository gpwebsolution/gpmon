/// Serviço de áudio: trilha (loop), jingles, cries e efeitos sonoros originais.
///
/// Toda a mídia é gerada por `tools/generate_audio.py`; nada de terceiros.
/// Os ids e metadados (loop, volume, prioridade, intro) vêm de
/// [AudioManifest] (`assets/data/audio_manifest.json`), nunca hardcoded.
///
/// Recursos:
/// * pool de 8+ vozes de SFX com prioridade de canal;
/// * fade in/out, ducking de BGM durante jingles e loop sem emenda;
/// * volumes separados de BGM/SFX/master persistidos;
/// * pause/retomada quando o app vai para segundo plano;
/// * [skipDecorative] corta só os sons decorativos (A/B não empilha áudio).
library;

import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:shared_preferences/shared_preferences.dart';

import 'audio/audio_backend.dart';
import 'audio/audio_manifest.dart';
import 'maps.dart';

/// Barramentos de mixagem. O ganho compensa o loudness relativo de cada grupo
/// para que cries, jingles, SFX, BGM e ambiência soem equilibrados.
enum MixGroup { bgm, jingle, sfx, cry, ambient }

extension MixGroupX on MixGroup {
  // Cada grupo recebe um ganho para equilibrar o volume.
  double get gain => switch (this) {
        MixGroup.bgm => 1.0,
        MixGroup.jingle => 0.90,
        MixGroup.sfx => 1.0,
        MixGroup.cry => 1.08,
        MixGroup.ambient => 0.35,
      };

  static MixGroup of(AudioKind kind) => switch (kind) {
        AudioKind.bgm => MixGroup.bgm,
        AudioKind.jingle => MixGroup.jingle,
        AudioKind.cry => MixGroup.cry,
        AudioKind.sfx => MixGroup.sfx,
      };
}

// Centraliza música, efeitos, gritos e sons ambientes.
class AudioService {
  AudioService({AudioBackend? backend, AudioManifest? manifest})
      : _backend = backend ?? AudioplayersBackend(),
        _manifest = manifest ?? AudioManifest.empty;

  // Instância única usada pelo jogo inteiro.
  static final AudioService instance = AudioService();

  static const int _voiceCount = 8;
  static const int _loopVoice = _voiceCount - 1;
  static const int _ambientVoice = _voiceCount - 2;
  static const int _ambientPriority = 5;
  static const int _lowHpPriority = 65;

  /// Duração do fade ao trocar de área; o fade-out usa um terço disso.
  static const int areaFadeMs = 260;

  /// SFX que abaixam a BGM por um instante (crítico, desmaio e esfera).
  static const Set<String> _duckingSfx = {
    'sfx_crit',
    'sfx_faint',
    'sfx_ball_break',
  };

  /// Ducking curto: 50% do volume atual por 10 frames (~166 ms).
  static const int _duckFrames = 10;
  static const int _duckPercent = 50;

  AudioBackend _backend;
  AudioManifest _manifest;

  bool _initialized = false;
  bool _muted = false;
  bool _lifecyclePaused = false;

  double _master = 1.0;
  double _bgmVolume = 0.55;
  double _sfxVolume = 0.80;

  String? _currentBgm;
  String? _ambientId;
  bool _bgmPlaying = false;
  bool _jingleActive = false;
  bool _lowHpActive = false;
  int _duckGen = 0;

  final List<bool> _busy = List<bool>.filled(_voiceCount, false);
  final List<int> _priority = List<int>.filled(_voiceCount, -1);
  final List<int> _voiceGen = List<int>.filled(_voiceCount, 0);

  bool get muted => _muted;
  bool get lowHpActive => _lowHpActive;
  double get masterVolume => _master;
  double get bgmVolume => _bgmVolume;
  double get sfxVolume => _sfxVolume;
  String? get currentBgm => _currentBgm;
  AudioManifest get manifest => _manifest;

  double get _effBgm => _muted ? 0 : _master * _bgmVolume;
  double get _effSfx => _muted ? 0 : _master * _sfxVolume;

  // ------------------------------------------------------------ inicialização
  // Prepara backend, manifesto, preferências e sons.
  Future<void> init({
    AudioBackend? backend,
    AudioManifest? manifest,
    bool loadPrefs = true,
    int voices = _voiceCount,
  }) async {
    if (backend != null) _backend = backend;
    if (_initialized) return;
    _initialized = true;

    if (manifest != null) _manifest = manifest;
    if (_manifest.entries.isEmpty) {
      try {
        _manifest = await AudioManifest.load();
      } catch (_) {
        // Sem manifesto o jogo ainda funciona com as chamadas legadas.
      }
    }
    if (loadPrefs) await _loadPrefs();

    await _backend.init(sfxVoices: voices);
    await _applyVolumes();
    await _preload();
  }

  Future<void> _preload() async {
    try {
      final assets = <String>[
        for (final e in _manifest.entries.values)
          if (e.kind == AudioKind.sfx || e.kind == AudioKind.cry) e.asset,
      ];
      await _backend.preload(assets);
    } catch (_) {}
  }

  Future<void> _loadPrefs() async {
    try {
      final p = await SharedPreferences.getInstance();
      _muted = p.getBool('gpmon_muted') ?? false;
      _master = p.getDouble('gpmon_volume_master') ?? 1.0;
      _bgmVolume = p.getDouble('gpmon_volume_bgm') ?? 0.55;
      _sfxVolume = p.getDouble('gpmon_volume_sfx') ?? 0.80;
    } catch (_) {}
  }

  Future<void> _applyVolumes() async {
    try {
      await _backend.setBgmVolume(_effBgm);
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('gpmon_muted', _muted);
      await p.setDouble('gpmon_volume_master', _master);
      await p.setDouble('gpmon_volume_bgm', _bgmVolume);
      await p.setDouble('gpmon_volume_sfx', _sfxVolume);
    } catch (_) {}
  }

  // ------------------------------------------------------------ volumes
  Future<void> setMasterVolume(double value) async {
    _master = value.clamp(0.0, 1.0);
    await _applyVolumes();
    await _persist();
  }

  Future<void> setBgmVolume(double value) async {
    _bgmVolume = value.clamp(0.0, 1.0);
    await _applyVolumes();
    await _persist();
  }

  Future<void> setSfxVolume(double value) async {
    _sfxVolume = value.clamp(0.0, 1.0);
    await _persist();
  }

  Future<void> setVolumes({double? master, double? bgm, double? sfx}) async {
    if (master != null) _master = master.clamp(0.0, 1.0);
    if (bgm != null) _bgmVolume = bgm.clamp(0.0, 1.0);
    if (sfx != null) _sfxVolume = sfx.clamp(0.0, 1.0);
    await _applyVolumes();
    await _persist();
  }

  // Silencia tudo ou restaura a música atual.
  Future<void> setMuted(bool value) async {
    _muted = value;
    await _persist();
    if (value) {
      await _backend.setBgmVolume(0);
      await _backend.stopJingle();
      try {
        await _backend.stopAllSfx();
      } catch (_) {}
      _clearVoices();
      _lowHpActive = false;
      _ambientId = null;
    } else {
      await _applyVolumes();
      final id = _currentBgm;
      if (id != null) {
        await playBgm(id, force: true);
      }
    }
  }

  Future<void> toggleMute() => setMuted(!_muted);

  // ------------------------------------------------------------ catálogo
  // Busca os dados do som no manifesto ou usa padrão.
  AudioEntry _entry(String id, {AudioKind fallback = AudioKind.sfx}) {
    final normalized = AudioManifest.normalizeId(id);
    final found = _manifest.byId(normalized);
    if (found != null) return found;
    // Compatibilidade com chamadas legadas (`sfx_move.wav`, etc.).
    final raw = id.trim();
    final hasExt =
        RegExp(r'\.(wav|ogg|mp3|m4a|aac)$', caseSensitive: false).hasMatch(raw);
    final asset = hasExt ? raw : '$normalized.ogg';
    return AudioEntry(
      id: normalized,
      asset: asset,
      kind: fallback,
      priority: fallback == AudioKind.jingle ? 70 : 30,
      channel: fallback.name,
    );
  }

  String mapBgmAsset(String mapId) {
    try {
      return Maps.get(mapId).bgm;
    } catch (_) {
      return 'bgm_world.ogg';
    }
  }

  /// Troca a trilha da área com fade-out do trecho anterior + fade-in do novo.
  Future<void> playMap(String mapId) =>
      playBgm(mapBgmAsset(mapId), fadeMs: areaFadeMs, crossfade: true);

  // ------------------------------------------------------------ trilha
  // Troca a música com fade e evita reiniciar a mesma.
  Future<void> playBgm(
    String id, {
    bool force = false,
    int fadeMs = 90,
    bool crossfade = false,
  }) async {
    if (!_initialized) return;
    final entry = _entry(id, fallback: AudioKind.bgm);
    final key = entry.id;
    if (!force && _currentBgm == key && _bgmPlaying && !_jingleActive) return;
    final changing = _bgmPlaying && _currentBgm != null && _currentBgm != key;
    _currentBgm = key;
    _bgmPlaying = true;
    if (_muted) return;

    if (crossfade && changing && !_jingleActive) {
      await _backend.fadeBgmTo(0, fadeMs ~/ 3);
    }
    final target = _effBgm * entry.volume * MixGroup.bgm.gain;
    if (!_jingleActive) {
      await _backend.setBgmVolume(0);
    }
    unawaited(_backend.playBgm(
      entry.asset,
      intro: entry.intro,
      volume: 0,
      loop: entry.loop,
    ));
    if (!_jingleActive) {
      unawaited(_backend.fadeBgmTo(target, fadeMs));
    }
  }

  Future<void> stopBgm({int fadeMs = 80}) async {
    _currentBgm = null;
    _bgmPlaying = false;
    try {
      if (fadeMs > 0) await _backend.fadeBgmTo(0, fadeMs);
      await _backend.stopBgm();
    } catch (_) {}
  }

  // ------------------------------------------------------------ jingles
  /// Toca um jingle, faz ducking da BGM e depois retoma [thenBgm] (ou a atual).
  // Toca um jingle, abaixa a música e depois retoma.
  Future<void> playJingle(String id,
      {String? thenBgm, int duckPercent = 25}) async {
    if (!_initialized) return;
    final entry = _entry(id, fallback: AudioKind.jingle);
    final resume = thenBgm ?? _currentBgm;
    if (thenBgm != null) _currentBgm = _entry(thenBgm).id;
    if (_muted) return;

    _jingleActive = true;
    final duckTo = _effBgm * MixGroup.bgm.gain * (duckPercent / 100);
    unawaited(_backend.fadeBgmTo(duckTo, 60));
    final volume = _effSfx * entry.volume * MixGroup.jingle.gain;
    try {
      await _backend.playJingle(entry.asset, volume: volume);
    } catch (_) {}
    _jingleActive = false;

    if (_muted) return;
    if (resume != null) {
      final resumeEntry = _entry(resume, fallback: AudioKind.bgm);
      _currentBgm = resumeEntry.id;
      _bgmPlaying = true;
      unawaited(_backend.playBgm(
        resumeEntry.asset,
        intro: resumeEntry.intro,
        volume: 0,
        loop: resumeEntry.loop,
      ));
      unawaited(_backend.fadeBgmTo(
          _effBgm * resumeEntry.volume * MixGroup.bgm.gain, 120));
    } else {
      unawaited(_backend.fadeBgmTo(_effBgm * MixGroup.bgm.gain, 80));
    }
  }

  /// Abaixa a BGM por [_duckFrames] e restaura o volume do slider do usuário.
  ///
  /// Um contador de geração evita que cries/golpes seguidos acumulem ducks ou
  /// restaurem cedo demais. Jingles já controlam o próprio ducking.
  Future<void> _duckBgm() async {
    if (!_initialized || _muted || _jingleActive || !_bgmPlaying) return;
    final id = _currentBgm;
    if (id == null) return;
    final gen = ++_duckGen;
    final base = _effBgm *
        _entry(id, fallback: AudioKind.bgm).volume *
        MixGroup.bgm.gain;
    final hold = _duckFrames * 1000 ~/ 60;
    unawaited(_backend.fadeBgmTo(base * (_duckPercent / 100), 30));
    await Future<void>.delayed(Duration(milliseconds: hold));
    if (gen != _duckGen || _muted || _jingleActive || !_bgmPlaying) return;
    final current = _currentBgm;
    if (current == null) return;
    unawaited(_backend.fadeBgmTo(
        _effBgm *
            _entry(current, fallback: AudioKind.bgm).volume *
            MixGroup.bgm.gain,
        90));
  }

  // ------------------------------------------------------------ cries
  Future<void> cry(String speciesId, {int priority = 90}) async {
    if (speciesId.isEmpty) return;
    unawaited(_duckBgm());
    await sfx('cry_$speciesId', priority: priority);
  }

  // ------------------------------------------------------------ SFX
  Future<void> sfx(String id, {int? priority}) async {
    if (!_initialized) return;
    if (_muted || _sfxVolume <= 0 || _master <= 0) return;
    final entry = _entry(id, fallback: AudioKind.sfx);
    final p = priority ?? entry.priority;
    final voice = _pickVoice(p);
    if (voice < 0) return;
    if (_duckingSfx.contains(entry.id)) unawaited(_duckBgm());
    _busy[voice] = true;
    _priority[voice] = p;
    final gen = ++_voiceGen[voice];
    final volume = (_effSfx * entry.volume * MixGroupX.of(entry.kind).gain)
        .clamp(0.0, 1.0);
    unawaited(_backend
        .playSfx(voice, entry.asset, volume: volume, loop: entry.loop)
        .whenComplete(() {
      if (_voiceGen[voice] != gen) return;
      _busy[voice] = false;
      _priority[voice] = -1;
    }));
  }

  int _pickVoice(int priority) {
    // Não rouba os loops de HP baixo nem da ambiência.
    for (var i = 0; i < _voiceCount; i++) {
      if (i == _loopVoice && _lowHpActive) continue;
      if (i == _ambientVoice && _ambientId != null) continue;
      if (!_busy[i]) return i;
    }
    var victim = -1;
    var lowest = priority;
    for (var i = 0; i < _voiceCount; i++) {
      if (i == _loopVoice && _lowHpActive) continue;
      if (i == _ambientVoice && _ambientId != null) continue;
      if (_priority[i] <= lowest) {
        lowest = _priority[i];
        victim = i;
      }
    }
    if (victim >= 0) {
      unawaited(_backend.stopSfx(victim));
      _voiceGen[victim]++;
      _busy[victim] = false;
      _priority[victim] = -1;
    }
    return victim;
  }

  // ------------------------------------------------------------ ambiência
  /// Toca um loop ambiente baixo no canal reservado; idempotente por id.
  Future<void> playAmbient(String id) async {
    if (!_initialized) return;
    final entry = _entry(id, fallback: AudioKind.bgm);
    final key = entry.id;
    if (_ambientId == key && _busy[_ambientVoice]) return;
    await stopAmbient();
    _ambientId = key;
    if (_muted || _sfxVolume <= 0 || _master <= 0) return;
    _busy[_ambientVoice] = true;
    _priority[_ambientVoice] = _ambientPriority;
    final gen = ++_voiceGen[_ambientVoice];
    final volume =
        (_effSfx * entry.volume * MixGroup.ambient.gain).clamp(0.0, 1.0);
    unawaited(_backend
        .playSfx(_ambientVoice, entry.asset, volume: volume, loop: true)
        .whenComplete(() {
      if (_voiceGen[_ambientVoice] != gen) return;
      _busy[_ambientVoice] = false;
      _priority[_ambientVoice] = -1;
    }));
  }

  Future<void> stopAmbient() async {
    _ambientId = null;
    _voiceGen[_ambientVoice]++;
    if (!_busy[_ambientVoice]) return;
    _busy[_ambientVoice] = false;
    _priority[_ambientVoice] = -1;
    try {
      await _backend.stopSfx(_ambientVoice);
    } catch (_) {}
  }

  // ------------------------------------------------------------ HP baixo
  Future<void> startLowHp() async {
    if (!_initialized) return;
    if (_muted || _lowHpActive) return;
    _lowHpActive = true;
    _busy[_loopVoice] = true;
    _priority[_loopVoice] = _lowHpPriority;
    final gen = ++_voiceGen[_loopVoice];
    try {
      unawaited(_backend
          .playSfx(
        _loopVoice,
        _entry('sfx_low_hp').asset,
        volume: _effSfx,
        loop: true,
      )
          .whenComplete(() {
        if (_voiceGen[_loopVoice] != gen) return;
        _busy[_loopVoice] = false;
        _priority[_loopVoice] = -1;
      }));
    } catch (_) {}
  }

  Future<void> stopLowHp() async {
    if (!_initialized || !_lowHpActive) return;
    _lowHpActive = false;
    _voiceGen[_loopVoice]++;
    _busy[_loopVoice] = false;
    _priority[_loopVoice] = -1;
    try {
      await _backend.stopSfx(_loopVoice);
    } catch (_) {}
  }

  // ------------------------------------------------------------ skip / ciclo
  /// A/B: conclui animações e corta apenas SFX decorativos (prioridade < 60).
  Future<void> skipDecorative() async {
    if (!_initialized) return;
    for (var i = 0; i < _voiceCount; i++) {
      if (i == _loopVoice && _lowHpActive) continue;
      if (i == _ambientVoice && _ambientId != null) continue;
      if (_busy[i] && _priority[i] < 60) {
        _voiceGen[i]++;
        _busy[i] = false;
        _priority[i] = -1;
        try {
          await _backend.stopSfx(i);
        } catch (_) {}
      }
    }
  }

  Future<void> stopAll() async {
    _currentBgm = null;
    _bgmPlaying = false;
    _jingleActive = false;
    _lowHpActive = false;
    _ambientId = null;
    _clearVoices();
    try {
      await _backend.stopJingle();
      await _backend.stopAllSfx();
      await _backend.stopBgm();
    } catch (_) {}
  }

  void _clearVoices() {
    for (var i = 0; i < _voiceCount; i++) {
      _voiceGen[i]++;
      _busy[i] = false;
      _priority[i] = -1;
    }
  }

  Future<void> onLifecycleChanged(AppLifecycleState state) async {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        if (!_lifecyclePaused) {
          _lifecyclePaused = true;
          try {
            await _backend.pauseBgm();
            await _backend.stopJingle();
            await _backend.stopAllSfx();
          } catch (_) {}
        }
      case AppLifecycleState.resumed:
        if (_lifecyclePaused) {
          _lifecyclePaused = false;
          try {
            await _backend.resumeBgm();
          } catch (_) {}
        }
      default:
        break;
    }
  }

  Future<void> dispose() async {
    try {
      await _backend.dispose();
    } catch (_) {}
  }
}
