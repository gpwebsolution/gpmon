/// Animações refinadas de status, recall e envio de criatura.
///
/// Os perfis são puros (testáveis sem widget) e o painter desenha os sprites
/// do atlas de FX em padrões distintos por condição: bolhas/veneno subindo,
/// brasas, faíscas elétricas, sono à deriva e gelo caindo.
library;

import 'dart:math';

import 'package:flutter/material.dart';

import '../../game/data/models.dart';
import '../fx/atlas.dart';
import '../fx/palette.dart';

// Modos de movimento das partículas de status.
enum StatusMotion { rise, ember, jitter, orbit, fall }

// Configuração visual de cada condição de status.
class StatusFxProfile {
  const StatusFxProfile({
    required this.color,
    required this.sprite,
    required this.count,
    required this.motion,
    this.flashAlpha = 0.3,
    this.tintAmount = 0.18,
  });

  final Color color;
  final String sprite;
  final int count;
  final StatusMotion motion;
  final double flashAlpha;
  final double tintAmount;
}

// Retorna cores, sprites e movimento para o status.
StatusFxProfile statusFxFor(Status status) => switch (status) {
      Status.poison => const StatusFxProfile(
          color: Color(0xFF9040A0),
          sprite: 'poison_bubble',
          count: 6,
          motion: StatusMotion.rise,
          flashAlpha: 0.28,
          tintAmount: 0.18,
        ),
      Status.toxic => const StatusFxProfile(
          color: Color(0xFFB030C0),
          sprite: 'poison_bubble',
          count: 9,
          motion: StatusMotion.rise,
          flashAlpha: 0.36,
          tintAmount: 0.26,
        ),
      Status.burn => const StatusFxProfile(
          color: Color(0xFFE05020),
          sprite: 'flame',
          count: 7,
          motion: StatusMotion.ember,
          flashAlpha: 0.34,
          tintAmount: 0.22,
        ),
      Status.paralysis => const StatusFxProfile(
          color: Color(0xFFE0B020),
          sprite: 'bolt_b',
          count: 5,
          motion: StatusMotion.jitter,
          flashAlpha: 0.30,
          tintAmount: 0.16,
        ),
      Status.sleep => const StatusFxProfile(
          color: Color(0xFF604080),
          sprite: 'zzz_small',
          count: 4,
          motion: StatusMotion.orbit,
          flashAlpha: 0.22,
          tintAmount: 0.14,
        ),
      Status.freeze => const StatusFxProfile(
          color: Color(0xFF60C8D8),
          sprite: 'ice',
          count: 6,
          motion: StatusMotion.fall,
          flashAlpha: 0.26,
          tintAmount: 0.20,
        ),
      Status.none => const StatusFxProfile(
          color: Color(0xFFFFFFFF),
          sprite: 'spark',
          count: 4,
          motion: StatusMotion.rise,
        ),
    };

/// Partículas de status orbitando/subindo/caindo ao redor do alvo.
class StatusFxPainter extends CustomPainter {
  StatusFxPainter({
    required this.profile,
    required this.t,
    required this.center,
    this.gb = false,
  });

  final StatusFxProfile profile;
  final double t;
  final Offset center;
  final bool gb;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final n = max(1, profile.count);
    for (var i = 0; i < n; i++) {
      final local = _local(i, n);
      final pos = _position(i, n, local);
      final opacity = (1 - local).clamp(0.0, 1.0) * 0.95;
      _sprite(
        canvas,
        profile.sprite,
        pos,
        frame: (local * 12).floor() + i,
        opacity: opacity,
        color: profile.color,
      );
    }
    _sprite(
      canvas,
      'psychic_ring',
      center,
      frame: (t * 4).floor(),
      opacity: (1 - t) * 0.45,
      color: profile.color,
      scale: 0.45 + 1.4 * t,
    );
  }

  // Calcula o progresso individual de cada partícula.
  double _local(int i, int n) {
    switch (profile.motion) {
      case StatusMotion.rise:
      case StatusMotion.ember:
      case StatusMotion.fall:
        final delay = (i / n) * 0.34;
        return ((t - delay) / 0.66).clamp(0.0, 1.0);
      case StatusMotion.jitter:
        return ((t * 3 + i / n) % 1.0);
      case StatusMotion.orbit:
        return t;
    }
  }

  // Define onde cada partícula aparece ao redor do alvo.
  Offset _position(int i, int n, double local) {
    final side = i - (n - 1) / 2;
    switch (profile.motion) {
      case StatusMotion.rise:
        return center +
            Offset(sin((local + i) * pi * 2) * 5 + side * 3, -22 * local);
      case StatusMotion.ember:
        return center +
            Offset(sin((local * 3 + i) * pi) * 4 + side * 3, -26 * local);
      case StatusMotion.jitter:
        return center +
            Offset(sin((local * 8 + i) * pi) * 11,
                cos((local * 6 + i) * pi) * 8 - 4);
      case StatusMotion.orbit:
        final a = local * 2 * pi + i * 2 * pi / n;
        return center + Offset(cos(a) * 15, sin(a) * 9 - 6);
      case StatusMotion.fall:
        return center + Offset(side * 4, -12 + 26 * local);
    }
  }

  void _sprite(
    Canvas canvas,
    String name,
    Offset pos, {
    required int frame,
    required double opacity,
    required Color color,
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
        Color.lerp(Colors.white, color, 0.4)!,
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
  bool shouldRepaint(covariant StatusFxPainter old) =>
      old.t != t ||
      old.center != center ||
      old.profile != profile ||
      old.gb != gb;
}

/// Feixe de recolhimento: coluna vermelha encolhendo + faíscas convergindo.
class RecallFxPainter extends CustomPainter {
  RecallFxPainter({
    required this.t,
    required this.center,
    this.color = const Color(0xFFFF4030),
    this.gb = false,
  });

  final double t;
  final Offset center;
  final Color color;
  final bool gb;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    // Desenha feixe vermelho e faíscas convergindo ao centro.
    final resolved = PaletteService.resolveColor(
      gb ? PaletteMode.gb : PaletteMode.sgb,
      color,
    );
    final beam = Paint()
      ..isAntiAlias = false
      ..color = resolved.withValues(alpha: (0.5 * (1 - t)).clamp(0.0, 1.0));
    final height = 44 * t + 2;
    final width = 6 * (1 - t) + 1;
    canvas.drawRect(
      Rect.fromCenter(center: center, width: width, height: height),
      beam,
    );
    for (var i = 0; i < 6; i++) {
      final a = i / 6 * 2 * pi + t * pi;
      final r = 26 * (1 - t) + 2;
      final pos = center + Offset(cos(a) * r, sin(a) * r * 0.7);
      _sprite(
        canvas,
        'spark',
        pos,
        frame: (t * 8).floor(),
        opacity: (1 - t) * 0.9,
      );
    }
  }

  void _sprite(
    Canvas canvas,
    String name,
    Offset pos, {
    required int frame,
    required double opacity,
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
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;
    if (!gb) {
      paint.colorFilter = ColorFilter.mode(
        Color.lerp(Colors.white, color, 0.4)!,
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
  bool shouldRepaint(covariant RecallFxPainter old) =>
      old.t != t || old.center != center || old.color != color || old.gb != gb;
}

/// Anel de materialização + faíscas subindo no envio da criatura.
class SpawnFxPainter extends CustomPainter {
  SpawnFxPainter({
    required this.t,
    required this.center,
    this.color = const Color(0xFFFFFFFF),
    this.gb = false,
  });

  final double t;
  final Offset center;
  final Color color;
  final bool gb;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    // Desenha anel e faíscas subindo na materialização.
    final p = 1 - pow(1 - t, 2).toDouble();
    _sprite(
      canvas,
      'psychic_ring',
      center,
      frame: (p * 4).floor(),
      opacity: (1 - p) * 0.7,
      scale: 0.4 + 1.6 * p,
    );
    for (var i = 0; i < 6; i++) {
      final a = i / 6 * 2 * pi + 0.4;
      final r = 4 + 22 * p;
      final pos = center + Offset(cos(a) * r, sin(a) * r * 0.55 - 4 * p);
      _sprite(
        canvas,
        'spark',
        pos,
        frame: (p * 8).floor(),
        opacity: (1 - p) * 0.9,
      );
    }
  }

  void _sprite(
    Canvas canvas,
    String name,
    Offset pos, {
    required int frame,
    required double opacity,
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
        Color.lerp(Colors.white, color, 0.35)!,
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
  bool shouldRepaint(covariant SpawnFxPainter old) =>
      old.t != t || old.center != center || old.color != color || old.gb != gb;
}
