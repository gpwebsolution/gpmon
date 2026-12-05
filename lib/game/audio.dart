/// Serviço de áudio: trilha (loop), jingles e efeitos sonoros originais.
/// Tudo é gerado por tools/generate_audio.py; nada de mídia de terceiros.
library;
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  static const _muteKey = 'gpmon_muted';

  final AudioPlayer _bgm = AudioPlayer();
  final AudioPlayer _jingle = AudioPlayer();
  final List<AudioPlayer> _sfx = [];

  bool _initialized = false;
  bool _muted = false;
  int _sfxIdx = 0;
  String? _currentBgm;

  bool get muted => _muted;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    try {
      final p = await SharedPreferences.getInstance();
      _muted = p.getBool(_muteKey) ?? false;
    } catch (_) {}
    try {
      await _bgm.setReleaseMode(ReleaseMode.loop);
      await _bgm.setVolume(0.45);
      await _jingle.setReleaseMode(ReleaseMode.stop);
      await _jingle.setVolume(0.55);
      for (var i = 0; i < 4; i++) {
        final p = AudioPlayer();
        await p.setReleaseMode(ReleaseMode.stop);
        await p.setVolume(0.75);
        _sfx.add(p);
      }
    } catch (_) {}
  }

  Future<void> setMuted(bool value) async {
    _muted = value;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_muteKey, value);
    } catch (_) {}
    try {
      if (value) {
        await _bgm.pause();
        await _jingle.stop();
      } else if (_currentBgm != null) {
        await playBgm(_currentBgm!, force: true);
      }
    } catch (_) {}
  }

  Future<void> toggleMute() => setMuted(!_muted);

  String mapBgmAsset(String mapId) => switch (mapId) {
        'route1' => 'bgm_route.wav',
        'center' => 'bgm_center.wav',
        _ => 'bgm_world.wav',
      };

  Future<void> playMap(String mapId) => playBgm(mapBgmAsset(mapId));

  Future<void> playBgm(String asset, {bool force = false}) async {
    if (!force && _currentBgm == asset && _bgm.state == PlayerState.playing) {
      return;
    }
    _currentBgm = asset;
    if (_muted) return;
    try {
      await _bgm.stop();
      await _bgm.play(AssetSource('audio/$asset'));
    } catch (_) {}
  }

  Future<void> stopBgm() async {
    _currentBgm = null;
    try {
      await _bgm.stop();
    } catch (_) {}
  }

  /// Toca um jingle curto e depois retoma a trilha [thenBgm].
  Future<void> playJingle(String asset, {String? thenBgm}) async {
    if (thenBgm != null) _currentBgm = thenBgm;
    if (_muted) return;
    try {
      await _bgm.stop();
      await _jingle.stop();
      await _jingle.play(AssetSource('audio/$asset'));
    } catch (_) {
      return;
    }
    try {
      final done = _jingle.onPlayerComplete.first;
      await done;
      final resume = _currentBgm;
      if (!_muted && resume != null) {
        await _bgm.play(AssetSource('audio/$resume'));
      }
    } catch (_) {}
  }

  Future<void> sfx(String asset) async {
    if (_muted || _sfx.isEmpty) return;
    try {
      final p = _sfx[_sfxIdx];
      _sfxIdx = (_sfxIdx + 1) % _sfx.length;
      await p.stop();
      await p.play(AssetSource('audio/$asset'));
    } catch (_) {}
  }
}
