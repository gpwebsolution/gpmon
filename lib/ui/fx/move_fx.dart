/// Animações de golpe por tipo, no estilo dos jogos clássicos.
///
/// A categoria vem do campo `anim` de `moves.json` (contact/fire/water/...);
/// o tipo decide cor e partículas de reserva. Tudo é desenhado a partir do
/// atlas de FX com frames a 60 FPS, sem alocar imagens por frame.
library;

import 'dart:math';

import 'package:flutter/material.dart'
    show
        BlendMode,
        Canvas,
        Color,
        ColorFilter,
        Colors,
        Curves,
        CustomPainter,
        FilterQuality,
        Offset,
        Paint,
        Rect,
        Size;

import '../../game/data/models.dart';
import 'atlas.dart';

// Caminhos possíveis que os projéteis podem seguir.
enum MoveFxPath { none, linear, arc, rain }

// Parâmetros visuais e sonoros de uma animação de golpe.
class MoveFxSpec {
  const MoveFxSpec({
    required this.frames,
    required this.impactAt,
    required this.impactSprite,
    required this.impactCount,
    required this.color,
    this.projectile,
    this.projectiles = 1,
    this.path = MoveFxPath.none,
    this.arc = 16,
    this.trail = 0,
    this.spin = false,
    this.ring = false,
    this.status = false,
    this.flashAlpha = 0,
    this.tintAmount = 0,
    this.sfx,
  });

  final int frames;
  final double impactAt;
  final String? projectile;
  final int projectiles;
  final MoveFxPath path;
  final double arc;
  final int trail;
  final bool spin;
  final bool ring;
  final bool status;
  final String impactSprite;
  final int impactCount;
  final Color color;
  final double flashAlpha;
  final double tintAmount;

  /// SFX de abertura do golpe (frame 0), quando conhecido.
  final String? sfx;
}

/// Mapeia `anim`/tipo para uma animação concreta. Mantém os golpes existentes
/// cobertos e já prevê os tipos futuros.
MoveFxSpec moveFxFor(
  String anim,
  ElementType type, {
  int power = 0,
  bool self = false,
  bool drain = false,
}) {
  final color = type.color;
  switch (anim) {
    case 'contact':
      return MoveFxSpec(
        frames: 26,
        impactAt: 0.45,
        impactSprite: power >= 60 ? 'star_large' : 'star_mid',
        impactCount: power >= 60 ? 10 : 7,
        color: color,
        flashAlpha: 0.35,
        sfx: 'sfx_move_contact',
      );
    case 'fire':
      return const MoveFxSpec(
        frames: 38,
        impactAt: 0.62,
        projectile: 'flame',
        projectiles: 3,
        path: MoveFxPath.arc,
        arc: 18,
        trail: 3,
        impactSprite: 'explosion',
        impactCount: 1,
        color: Color(0xFFF08030),
        flashAlpha: 0.55,
        tintAmount: 0.18,
        sfx: 'sfx_move_fire',
      ).withColor(color);
    case 'water':
      return const MoveFxSpec(
        frames: 38,
        impactAt: 0.64,
        projectile: 'drop',
        projectiles: 4,
        path: MoveFxPath.arc,
        arc: 10,
        trail: 2,
        impactSprite: 'wave',
        impactCount: 5,
        color: Color(0xFF6890F0),
        flashAlpha: 0.40,
        tintAmount: 0.16,
        sfx: 'sfx_move_water',
      ).withColor(color);
    case 'grass':
      return MoveFxSpec(
        frames: 38,
        impactAt: 0.62,
        projectile: 'leaf',
        projectiles: 3,
        path: MoveFxPath.arc,
        arc: 20,
        trail: 2,
        spin: true,
        impactSprite: drain ? 'heal_shine' : 'leaf',
        impactCount: 6,
        color: color,
        flashAlpha: 0.35,
        tintAmount: 0.14,
        sfx: 'sfx_move_grass',
      );
    case 'poison':
      return MoveFxSpec(
        frames: 36,
        impactAt: 0.60,
        projectile: 'poison_bubble',
        projectiles: 3,
        path: MoveFxPath.rain,
        trail: 1,
        impactSprite: 'poison_bubble',
        impactCount: 7,
        color: color,
        flashAlpha: 0.35,
        tintAmount: 0.20,
        sfx: 'sfx_move_poison',
      );
    case 'ice':
      return MoveFxSpec(
        frames: 34,
        impactAt: 0.55,
        projectile: 'ice',
        projectiles: 4,
        path: MoveFxPath.linear,
        trail: 2,
        impactSprite: 'ice',
        impactCount: 7,
        color: color,
        flashAlpha: 0.45,
        tintAmount: 0.16,
        sfx: 'sfx_move_ice',
      );
    case 'status_up':
      return MoveFxSpec(
        frames: 34,
        impactAt: 0.35,
        impactSprite: 'arrow_up_l',
        impactCount: 5,
        color: color,
        flashAlpha: 0.25,
        tintAmount: 0.10,
        sfx: 'sfx_stat_up',
      );
    case 'status_down':
      return MoveFxSpec(
        frames: 34,
        impactAt: 0.40,
        impactSprite: 'arrow_down_l',
        impactCount: 5,
        color: color,
        flashAlpha: 0.25,
        tintAmount: 0.10,
        sfx: 'sfx_stat_down',
      );
    case 'status_heal':
      return MoveFxSpec(
        frames: 36,
        impactAt: 0.35,
        impactSprite: 'heal_shine',
        impactCount: 8,
        color: color,
        flashAlpha: 0.30,
        tintAmount: 0.14,
        sfx: 'sfx_heal',
      );
    case 'status_sleep':
      return MoveFxSpec(
        frames: 36,
        impactAt: 0.30,
        impactSprite: 'zzz_mid',
        impactCount: 5,
        color: color,
        flashAlpha: 0.15,
        tintAmount: 0.10,
        sfx: 'sfx_status_sleep',
      );
    case 'status_poison':
      return MoveFxSpec(
        frames: 34,
        impactAt: 0.55,
        projectile: 'poison_bubble',
        projectiles: 3,
        path: MoveFxPath.rain,
        trail: 1,
        impactSprite: 'poison_bubble',
        impactCount: 7,
        color: color,
        flashAlpha: 0.30,
        tintAmount: 0.18,
        sfx: 'sfx_status_poison',
      );
    case 'status_paralyze':
      return MoveFxSpec(
        frames: 32,
        impactAt: 0.55,
        projectile: 'bolt_a',
        projectiles: 2,
        path: MoveFxPath.linear,
        trail: 1,
        impactSprite: 'spark',
        impactCount: 7,
        color: color,
        flashAlpha: 0.60,
        tintAmount: 0.10,
        sfx: 'sfx_status_paralysis',
      );
    case 'status_confuse':
      return MoveFxSpec(
        frames: 34,
        impactAt: 0.40,
        impactSprite: 'confuse_star',
        impactCount: 6,
        color: color,
        ring: true,
        flashAlpha: 0.20,
        tintAmount: 0.12,
        sfx: 'sfx_status',
      );
    case 'status':
      return MoveFxSpec(
        frames: 34,
        impactAt: 0.30,
        impactSprite: self ? 'heal_shine' : 'spark',
        impactCount: 6,
        color: color,
        ring: true,
        status: true,
        flashAlpha: 0.20,
        tintAmount: 0.10,
        sfx: 'sfx_status',
      );
    case 'bug':
      return moveFxFor('grass', type, power: power, drain: drain)
          .withSfx('sfx_move_bug');
    case 'fighting':
      return moveFxFor('contact', type, power: power)
          .withSfx('sfx_move_fighting');
  }
  // Reserva por tipo (golpes novos sem `anim` dedicado).
  return switch (type) {
    ElementType.fire => moveFxFor('fire', type, power: power),
    ElementType.water => moveFxFor('water', type, power: power),
    ElementType.grass ||
    ElementType.bug =>
      moveFxFor('grass', type, power: power, drain: drain),
    ElementType.poison => moveFxFor('poison', type, power: power),
    ElementType.ice => moveFxFor('ice', type, power: power),
    ElementType.electric => MoveFxSpec(
        frames: 32,
        impactAt: 0.55,
        projectile: 'bolt_a',
        projectiles: 3,
        path: MoveFxPath.linear,
        trail: 1,
        impactSprite: 'spark',
        impactCount: 8,
        color: color,
        flashAlpha: 0.65,
        tintAmount: 0.10,
        sfx: 'sfx_move_electric',
      ),
    ElementType.psychic || ElementType.ghost => MoveFxSpec(
        frames: 34,
        impactAt: 0.45,
        impactSprite: 'psychic_ring',
        impactCount: 5,
        color: color,
        ring: true,
        flashAlpha: 0.25,
        tintAmount: 0.16,
        sfx: type == ElementType.ghost ? 'sfx_move_ghost' : 'sfx_move_psychic',
      ),
    ElementType.ground || ElementType.rock => MoveFxSpec(
        frames: 30,
        impactAt: 0.50,
        projectile: 'pebble',
        projectiles: 4,
        path: MoveFxPath.arc,
        arc: 12,
        impactSprite: 'pebble',
        impactCount: 7,
        color: color,
        flashAlpha: 0.25,
        sfx: type == ElementType.rock ? 'sfx_move_rock' : 'sfx_move_ground',
      ),
    ElementType.flying => MoveFxSpec(
        frames: 28,
        impactAt: 0.50,
        projectile: 'speed_line',
        projectiles: 3,
        path: MoveFxPath.linear,
        trail: 2,
        impactSprite: 'star_small',
        impactCount: 6,
        color: color,
        flashAlpha: 0.30,
        sfx: 'sfx_move_flying',
      ),
    ElementType.dragon => MoveFxSpec(
        frames: 36,
        impactAt: 0.60,
        projectile: 'flame',
        projectiles: 3,
        path: MoveFxPath.arc,
        arc: 14,
        trail: 2,
        impactSprite: 'star_large',
        impactCount: 8,
        color: color,
        flashAlpha: 0.45,
        sfx: 'sfx_move_dragon',
      ),
    _ => moveFxFor('contact', type, power: power),
  };
}

extension on MoveFxSpec {
  MoveFxSpec withColor(Color c) => MoveFxSpec(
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
        color: c,
        flashAlpha: flashAlpha,
        tintAmount: tintAmount,
        sfx: sfx,
      );

  MoveFxSpec withSfx(String value) => MoveFxSpec(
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
        color: color,
        flashAlpha: flashAlpha,
        tintAmount: tintAmount,
        sfx: value,
      );
}

/// Desenha um golpe em tela cheia (160×144 lógicos). [t] vai de 0 a 1.
class MoveFxPainter extends CustomPainter {
  MoveFxPainter({
    required this.spec,
    required this.t,
    required this.from,
    required this.to,
    this.gb = false,
  });

  final MoveFxSpec spec;
  final double t;
  final Offset from;
  final Offset to;
  final bool gb;

  @override
  // Desenha anel, projéteis e impacto conforme o tempo.
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    if (spec.ring) {
      _paintRing(canvas);
    }
    if (spec.projectile != null) {
      _paintProjectiles(canvas);
    } else {
      _paintSpeedLines(canvas);
    }
    _paintImpact(canvas);
  }

  // Cria anéis expansivos no alvo e faíscas se for status.
  void _paintRing(Canvas canvas) {
    final center = to;
    final growth = Curves.easeOut.transform(t.clamp(0.0, 1.0));
    for (var i = 0; i < 3; i++) {
      final p = ((growth - i * 0.16) / 0.7).clamp(0.0, 1.0);
      if (p <= 0) continue;
      _sprite(
        canvas,
        'psychic_ring',
        center,
        frame: (p * 4).floor(),
        scale: 0.6 + 1.8 * p,
        opacity: (1 - p) * 0.9,
        color: spec.color,
      );
    }
    if (spec.status) {
      for (var i = 0; i < 3; i++) {
        final a = t * 2 * pi + i * 2 * pi / 3;
        final pos = center + Offset(cos(a) * 18, sin(a) * 12 - 8);
        _sprite(
          canvas,
          'spark',
          pos,
          frame: (t * 12).floor(),
          scale: 0.9,
          opacity: 1 - t,
          color: spec.color,
        );
      }
    }
  }

  // Desenha projéteis com atraso e rastro ao longo do caminho.
  void _paintProjectiles(Canvas canvas) {
    final n = max(1, spec.projectiles);
    for (var i = 0; i < n; i++) {
      final delay = (i / n) * 0.34;
      final local = ((t - delay) / 0.56).clamp(0.0, 1.0);
      if (local <= 0 || local >= 1) continue;
      final side = i.isEven ? 1.0 : -1.0;
      for (var k = spec.trail; k >= 0; k--) {
        final p = (local - k * 0.07).clamp(0.0, 1.0);
        if (p <= 0) continue;
        final pos = _path(p, side, i);
        final fade = k == 0 ? 1.0 : 1 - k / (spec.trail + 1.0);
        _sprite(
          canvas,
          spec.projectile!,
          pos,
          frame: (local * 12).floor() + k,
          scale: (k == 0 ? 1.2 : 0.9) * 0.9,
          opacity: fade * (k == 0 ? 1.0 : 0.55),
          rot: spec.spin ? local * 6 * pi * side : 0,
          color: spec.color,
        );
      }
    }
  }

  Offset _path(double p, double side, int index) {
    switch (spec.path) {
      case MoveFxPath.linear:
        final jitter = side * (index.isEven ? 2.0 : -2.0);
        return Offset.lerp(from, to, p)! + Offset(0, jitter * sin(p * pi));
      case MoveFxPath.arc:
        final base = Offset.lerp(from, to, p)!;
        return base +
            Offset(0, -spec.arc * sin(pi * p)) +
            Offset(side * 2.5 * sin(p * pi * 2), 0);
      case MoveFxPath.rain:
        final x = to.dx + side * (6 + index * 4);
        final y = from.dy + (to.dy - from.dy) * p;
        return Offset(x, y);
      case MoveFxPath.none:
        return from;
    }
  }

  // Mostra linhas de velocidade antes do impacto do golpe.
  void _paintSpeedLines(Canvas canvas) {
    if (t >= spec.impactAt) return;
    final p = (t / spec.impactAt).clamp(0.0, 1.0);
    for (var i = 0; i < 3; i++) {
      final off = Offset.fromDirection(
        (to - from).direction,
        -10 + i * 6.0,
      );
      final pos = Offset.lerp(from, to, p * 0.6)! + off;
      _sprite(
        canvas,
        'speed_line',
        pos,
        frame: (p * 12).floor(),
        scale: 0.8,
        opacity: (1 - p) * 0.7,
        color: spec.color,
      );
    }
  }

  // Espalha sprites de impacto a partir do ponto do alvo.
  void _paintImpact(Canvas canvas) {
    if (t < spec.impactAt) return;
    final e = ((t - spec.impactAt) / (1 - spec.impactAt)).clamp(0.0, 1.0);
    final grow = Curves.easeOut.transform(e);
    if (spec.impactSprite == 'explosion') {
      _sprite(
        canvas,
        'explosion',
        to,
        frame: (e * 6).floor(),
        scale: 1.4 + 0.8 * e,
        opacity: 1 - e,
      );
    }
    for (var i = 0; i < spec.impactCount; i++) {
      final a = i / spec.impactCount * 2 * pi + 0.3;
      final r = 3 + 18 * grow;
      final pos = to + Offset(cos(a) * r, sin(a) * r * 0.75);
      _sprite(
        canvas,
        spec.impactSprite,
        pos,
        frame: (e * 12).floor() + i,
        scale: 0.9 + 0.5 * (1 - e),
        opacity: (1 - e) * 0.95,
        rot: spec.spin ? a : 0,
        color: spec.color,
      );
    }
  }

  void _sprite(
    Canvas canvas,
    String name,
    Offset pos, {
    int frame = 0,
    double scale = 1,
    double opacity = 1,
    double rot = 0,
    Color? color,
  }) {
    final s = FxAtlas.maybe(name);
    if (s == null) return;
    final image = FxAtlas.decodedImage(s.image, gb: gb);
    if (image == null) return;
    canvas.save();
    if (opacity < 0.99) {
      canvas.saveLayer(
        null,
        Paint()
          ..color = Colors.white.withValues(alpha: opacity.clamp(0.0, 1.0)),
      );
    }
    canvas.translate(pos.dx, pos.dy);
    if (rot != 0) canvas.rotate(rot);
    if (scale != 1) canvas.scale(scale);
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;
    if (color != null && !gb) {
      final tint = Color.lerp(Colors.white, color, 0.35)!;
      paint.colorFilter = ColorFilter.mode(tint, BlendMode.modulate);
    }
    final dst =
        Rect.fromLTWH(-s.w / 2, -s.h / 2, s.w.toDouble(), s.h.toDouble());
    canvas.drawImageRect(image, s.frameRect(frame), dst, paint);
    if (opacity < 0.99) canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MoveFxPainter old) =>
      old.t != t ||
      old.spec != spec ||
      old.from != from ||
      old.to != to ||
      old.gb != gb;
}

/// Setas de aumento/redução de atributo subindo ou descendo do alvo.
class StatFxPainter extends CustomPainter {
  StatFxPainter({
    required this.up,
    required this.t,
    required this.center,
    required this.color,
    this.gb = false,
  });

  final bool up;
  final double t;
  final Offset center;
  final Color color;
  final bool gb;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final name = up ? 'arrow_up_l' : 'arrow_down_l';
    for (var wave = 0; wave < 2; wave++) {
      for (var i = 0; i < 3; i++) {
        final delay = i * 0.12 + wave * 0.18;
        final p = ((t - delay) / 0.7).clamp(0.0, 1.0);
        if (p <= 0) continue;
        final spread = (i - 1) * 11.0 - wave * 5.5;
        final rise = (up ? -22 : 22) * p + wave * 4;
        final pos = center + Offset(spread, rise);
        _draw(
          canvas,
          name,
          pos,
          frame: (p * 12).floor(),
          opacity: (1 - p) * (wave == 0 ? 0.95 : 0.6),
          scale: wave == 0 ? 1 : 0.75,
        );
      }
    }
    _draw(
      canvas,
      'psychic_ring',
      center,
      frame: (t * 4).floor(),
      opacity: (1 - t) * 0.4,
      scale: 0.5 + 1.2 * t,
    );
  }

  void _draw(
    Canvas canvas,
    String name,
    Offset pos, {
    int frame = 0,
    double opacity = 1,
    double scale = 1,
  }) {
    final s = FxAtlas.maybe(name);
    if (s == null) return;
    final image = FxAtlas.decodedImage(s.image, gb: gb);
    if (image == null) return;
    canvas.save();
    canvas.saveLayer(
      null,
      Paint()..color = Colors.white.withValues(alpha: opacity.clamp(0.0, 1.0)),
    );
    canvas.translate(pos.dx, pos.dy);
    if (scale != 1) canvas.scale(scale);
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;
    if (!gb) {
      paint.colorFilter = ColorFilter.mode(
        Color.lerp(Colors.white, color, 0.45)!,
        BlendMode.modulate,
      );
    }
    canvas.drawImageRect(
      image,
      s.frameRect(frame),
      Rect.fromLTWH(-s.w / 2, -s.h / 2, s.w.toDouble(), s.h.toDouble()),
      paint,
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant StatFxPainter old) =>
      old.t != t ||
      old.up != up ||
      old.center != center ||
      old.color != color ||
      old.gb != gb;
}
