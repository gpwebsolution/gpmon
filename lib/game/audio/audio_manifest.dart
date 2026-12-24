/// Manifesto de áudio: liga ids estáveis (`bgm_battle_wild`, `sfx_hit_super`)
/// aos arquivos OGG/Vorbis, tipo, loop, volume e prioridade de canal.
///
/// O manifesto é gerado por `tools/generate_audio.py` junto com os OGGs, de
/// modo que nomes/coordenadas de áudio nunca ficam espalhados pelo Dart.
library;

import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

// Categorias de áudio reconhecidas pelo manifesto.
enum AudioKind { bgm, jingle, sfx, cry }

// Converte o tipo textual do JSON no enum.
extension AudioKindX on AudioKind {
  static AudioKind fromId(String? id) => switch (id) {
        'bgm' => AudioKind.bgm,
        'jingle' => AudioKind.jingle,
        'cry' => AudioKind.cry,
        _ => AudioKind.sfx,
      };
}

// Entrada individual com asset, loop e prioridade.
class AudioEntry {
  const AudioEntry({
    required this.id,
    required this.asset,
    required this.kind,
    this.loop = false,
    this.intro,
    this.volume = 1.0,
    this.priority = 0,
    this.channel = 'sfx',
  });

  final String id;
  final String asset;
  final AudioKind kind;
  final bool loop;

  /// Arquivo de introdução tocado uma vez antes do loop (opcional).
  final String? intro;
  final double volume;

  /// Prioridade do canal: sons de prioridade alta não são roubados por baixos.
  final int priority;
  final String channel;

  factory AudioEntry.fromJson(String id, Map<String, dynamic> json) {
    // Lê campos opcionais com valores padrão seguros.
    final asset = (json['asset'] as String?) ?? '$id.ogg';
    return AudioEntry(
      id: id,
      asset: asset,
      kind: AudioKindX.fromId(json['kind'] as String?),
      loop: json['loop'] == true,
      intro: json['intro'] as String?,
      volume: (json['volume'] as num?)?.toDouble() ?? 1.0,
      priority: (json['priority'] as num?)?.toInt() ?? 0,
      channel: (json['channel'] as String?) ?? 'sfx',
    );
  }
}

// Conjunto indexado de sons carregado do JSON.
class AudioManifest {
  const AudioManifest(this.entries);

  static const AudioManifest empty = AudioManifest({});

  final Map<String, AudioEntry> entries;

  static Future<AudioManifest> load({AssetBundle? bundle}) async {
    final b = bundle ?? rootBundle;
    final raw = await b.loadString('assets/data/audio_manifest.json');
    // Valida estrutura básica antes de montar entradas.
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw StateError('audio_manifest.json não contém um objeto JSON');
    }
    final rawEntries = decoded['entries'];
    if (rawEntries is! Map) {
      throw StateError('audio_manifest.json sem "entries"');
    }
    final entries = <String, AudioEntry>{};
    rawEntries.forEach((key, value) {
      if (value is! Map) return;
      final id = key.toString();
      entries[id] = AudioEntry.fromJson(id, Map<String, dynamic>.from(value));
    });
    return AudioManifest(entries);
  }

  AudioEntry? byId(String id) => entries[normalizeId(id)];

  /// Aceita `sfx_hit.ogg`, `sfx_hit.wav`, `audio/sfx_hit` ou `sfx_hit`.
  static String normalizeId(String raw) {
    // Remove pasta e extensão para aceitar vários formatos.
    var s = raw.trim();
    final slash = s.lastIndexOf(RegExp(r'[/\\]'));
    if (slash >= 0) s = s.substring(slash + 1);
    return s.replaceFirst(
        RegExp(r'\.(wav|ogg|mp3|m4a|aac)$', caseSensitive: false), '');
  }
}
