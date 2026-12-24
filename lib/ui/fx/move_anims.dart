/// Sistema declarativo de animação por golpe.
///
/// `assets/data/move_anims.json` descreve, para cada golpe, a duração em
/// frames, o instante do impacto, as partículas (reaproveitando [MoveFxSpec])
/// e uma sequência de átomos (`sfx`, `shake`, `flash`, `tint`, `darken`,
/// `invert`, `hideTarget`) disparados em frames exatos. Golpes novos não
/// exigem Dart: basta adicionar uma entrada no JSON.
library;

import 'dart:convert';
import 'dart:ui' show Color;

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../../game/data/models.dart';
import 'atlas.dart';
import 'frame_clock.dart';
import 'move_fx.dart';
import 'timeline.dart';

// Evento disparado em um frame específico da animação.
class MoveAnimAtom {
  const MoveAnimAtom({
    required this.kind,
    required this.frame,
    this.sprite,
    this.sfx,
    this.amount = 0,
    this.frames = 0,
  });

  final String kind;
  final int frame;
  final String? sprite;
  final String? sfx;
  final double amount;
  final int frames;
}

// Definição completa de uma animação de golpe.
class MoveAnim {
  const MoveAnim({
    required this.id,
    required this.frames,
    required this.impactAt,
    required this.color,
    required this.path,
    required this.atoms,
    this.projectile,
    this.projectiles = 1,
    this.arc = 16,
    this.trail = 0,
    this.spin = false,
    this.ring = false,
    this.status = false,
    this.impactSprite = 'spark',
    this.impactCount = 4,
  });

  final String id;
  final int frames;
  final double impactAt;
  final String color; // 'type' ou '#RRGGBB'
  final MoveFxPath path;
  final String? projectile;
  final int projectiles;
  final double arc;
  final int trail;
  final bool spin;
  final bool ring;
  final bool status;
  final String impactSprite;
  final int impactCount;
  final List<MoveAnimAtom> atoms;

  int get impactFrame => (frames * impactAt).round().clamp(0, frames);

  MoveFxSpec specFor(ElementType type) => MoveFxSpec(
        frames: frames,
        impactAt: impactAt,
        projectile: projectile,
        projectiles: projectiles,
        path: path,
        arc: arc,
        trail: trail,
        spin: spin,
        ring: ring,
        status: status,
        impactSprite: impactSprite,
        impactCount: impactCount,
        color: _colorFor(type),
        flashAlpha: 0,
        tintAmount: 0,
      );

  Color _colorFor(ElementType type) {
    if (color == 'type' || color.isEmpty) return type.color;
    final hex = color.replaceFirst('#', '');
    if (hex.length == 6) {
      return Color(0xFF000000 | int.parse(hex, radix: 16));
    }
    return type.color;
  }

  static MoveAnim fallback(Move m) {
    final spec = moveFxFor(m.anim, m.type,
        power: m.power, self: m.targetSelf, drain: m.drain > 0);
    return MoveAnim.fromSpec(m.id, spec);
  }

  /// Converte uma [MoveFxSpec] em animação declarativa com os átomos padrão
  /// (SFX de abertura + tremor/flash no impacto).
  factory MoveAnim.fromSpec(String id, MoveFxSpec spec) {
    final impact = (spec.frames * spec.impactAt).round().clamp(0, spec.frames);
    return MoveAnim(
      id: id,
      frames: spec.frames,
      impactAt: spec.impactAt,
      color: 'type',
      path: spec.path,
      projectile: spec.projectile,
      projectiles: spec.projectiles,
      arc: spec.arc,
      trail: spec.trail,
      spin: spec.spin,
      ring: spec.ring,
      status: spec.status,
      impactSprite: spec.impactSprite,
      impactCount: spec.impactCount,
      atoms: [
        if (spec.sfx != null)
          MoveAnimAtom(kind: 'sfx', frame: 0, sfx: spec.sfx),
        MoveAnimAtom(
          kind: 'shake',
          frame: impact,
          amount: spec.impactCount >= 8 ? 2 : 1,
          frames: 8,
        ),
        MoveAnimAtom(
          kind: 'flash',
          frame: impact,
          amount: spec.flashAlpha > 0 ? spec.flashAlpha : 0.3,
          frames: 7,
        ),
      ],
    );
  }
}

// Carrega e guarda as animações declaradas no JSON.
class MoveAnims {
  MoveAnims._();

  static const _path = 'assets/data/move_anims.json';
  static final Map<String, MoveAnim> _anims = {};
  static bool _loaded = false;

  static bool get isLoaded => _loaded;
  static Map<String, MoveAnim> get all => Map.unmodifiable(_anims);

  static MoveAnim? forId(String id) => _anims[id];

  static MoveAnim forMove(Move m) => _anims[m.id] ?? MoveAnim.fallback(m);

  // Lê o JSON, valida sprites e sons e monta as animações.
  static Future<void> load({
    AssetBundle? bundle,
    Set<String>? knownSfx,
    bool validate = true,
  }) async {
    if (_loaded) return;
    final b = bundle ?? rootBundle;
    final raw = await b.loadString(_path);
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw DataException('move_anims.json não contém um objeto JSON');
    }
    final moves = decoded['moves'];
    if (moves is! Map) {
      throw DataException('move_anims.json sem "moves"');
    }

    moves.forEach((key, value) {
      final id = key.toString();
      if (value is! Map) {
        throw DataException('move_anims.json[$id] deve ser um objeto');
      }
      final json = Map<String, dynamic>.from(value);
      final frames = (json['frames'] as num?)?.toInt() ?? 0;
      if (frames <= 0) {
        throw DataException('move_anims.json[$id]: frames deve ser > 0');
      }
      final impactAt = (json['impactAt'] as num?)?.toDouble() ?? 0.5;
      if (impactAt <= 0 || impactAt > 1) {
        throw DataException(
            'move_anims.json[$id]: impactAt deve ficar em 0..1');
      }
      final projectile = json['projectile'] as String?;
      final impactSprite = (json['impactSprite'] as String?) ?? 'spark';
      if (validate && FxAtlas.isLoaded) {
        if (projectile != null && FxAtlas.maybe(projectile) == null) {
          throw DataException(
              'move_anims.json[$id]: sprite "$projectile" não existe no atlas');
        }
        if (FxAtlas.maybe(impactSprite) == null) {
          throw DataException(
              'move_anims.json[$id]: sprite "$impactSprite" não existe no atlas');
        }
      }

      final atoms = <MoveAnimAtom>[];
      final rawAtoms = json['atoms'];
      if (rawAtoms is List) {
        for (final rawAtom in rawAtoms) {
          if (rawAtom is! Map) {
            throw DataException('move_anims.json[$id].atoms inválido');
          }
          final atom = Map<String, dynamic>.from(rawAtom);
          final kind = atom['kind']?.toString();
          if (kind == null) {
            throw DataException('move_anims.json[$id]: átomo sem kind');
          }
          final atImpact = atom['atImpact'] == true;
          final frame = atImpact
              ? (frames * impactAt).round()
              : (atom['at'] as num?)?.toInt() ?? 0;
          if (frame < 0 || frame > frames) {
            throw DataException(
                'move_anims.json[$id]: frame $frame fora de 0..$frames');
          }
          final sfx = atom['sfx'] as String?;
          if (validate && knownSfx != null && sfx != null) {
            if (!knownSfx.contains(sfx)) {
              throw DataException(
                  'move_anims.json[$id]: sfx "$sfx" não existe no manifesto');
            }
          }
          atoms.add(MoveAnimAtom(
            kind: kind,
            frame: frame,
            sprite: atom['sprite'] as String?,
            sfx: sfx,
            amount: (atom['amount'] as num?)?.toDouble() ?? 0,
            frames: (atom['frames'] as num?)?.toInt() ?? 0,
          ));
        }
      }

      _anims[id] = MoveAnim(
        id: id,
        frames: frames,
        impactAt: impactAt,
        color: (json['color'] as String?) ?? 'type',
        path: _pathOf(json['path'] as String?),
        projectile: projectile,
        projectiles: (json['projectiles'] as num?)?.toInt() ?? 1,
        arc: (json['arc'] as num?)?.toDouble() ?? 16,
        trail: (json['trail'] as num?)?.toInt() ?? 0,
        spin: json['spin'] == true,
        ring: json['ring'] == true,
        status: json['status'] == true,
        impactSprite: impactSprite,
        impactCount: (json['impactCount'] as num?)?.toInt() ?? 4,
        atoms: atoms,
      );
    });
    _loaded = true;
  }

  static MoveFxPath _pathOf(String? id) => switch (id) {
        'linear' => MoveFxPath.linear,
        'arc' => MoveFxPath.arc,
        'rain' => MoveFxPath.rain,
        _ => MoveFxPath.none,
      };
}

/// Executor: anima `t` em frames e dispara cada átomo no frame declarado.
class MoveAnimPlayer {
  MoveAnimPlayer(this.anim);

  final MoveAnim anim;

  // Cria a timeline e dispara cada átomo uma única vez.
  Future<void> play(
    FrameClock clock, {
    required void Function(double t) onUpdate,
    required void Function(MoveAnimAtom atom) onAtom,
    CancelToken? token,
  }) {
    final fired = <MoveAnimAtom>{};
    return Timeline(clock, cancelToken: token)
        .add(FxTracks.d(
          anim.frames,
          from: 0,
          to: 1,
          onUpdate: (t) {
            onUpdate(t);
            final frame = t * anim.frames;
            for (final atom in anim.atoms) {
              if (!fired.contains(atom) && frame >= atom.frame) {
                fired.add(atom);
                onAtom(atom);
              }
            }
          },
        ))
        .play();
  }
}
