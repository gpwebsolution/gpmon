/// Partículas de tela fiéis ao Red (F51).
///
/// As rotinas de `engine/battle/animations.asm` desenham OAMs nos tilesets de
/// `gfx/battle/move_anim_0/1.png` (tiles de base `$31`). Aqui reproduzimos, em
/// coordenadas lógicas de 160×98, os efeitos que não são sprites de golpe:
/// gotas de água (Surf/Mist/Toxic), pétalas (Petal Dance), folhas (Razor Leaf),
/// bolas espirais (Focus Energy) e pilares de bolas subindo (Teleport/
/// Sky Attack).
library;

import 'dart:math';

import 'dart:ui';

import 'package:flutter/widgets.dart' show CustomPainter, Size;

// Tipos de partículas de tela usados nas animações.
enum Gen1ParticleKind {
  waterDroplets,
  petals,
  leaves,
  spiralBalls,
  shootBalls,
  shootManyBalls,
}

// Desenha as partículas conforme o tipo e o progresso.
class Gen1ParticlePainter extends CustomPainter {
  Gen1ParticlePainter({
    required this.kind,
    required this.t,
    required this.playerAttacking,
    required this.width,
    required this.arenaHeight,
    required this.image,
  });

  final Gen1ParticleKind kind;
  final double t;
  final bool playerAttacking;
  final double width;
  final double arenaHeight;
  final Image? image;

  static const double _gbWidth = 160;
  static const double _gbArena = 98;
  static const double _tile = 8;
  static const int _tilesPerRow = 16;

  // OAM tile - base `$31` dos tilesets de animação.
  static const int _dropletTile = 0x40; // $71
  static const int _ballTile = 0x49; // $7a
  static const int _leafTile = 0x06; // $37

  // Calcula escalas e prepara o desenho dos tiles.
  @override
  void paint(Canvas canvas, Size size) {
    final img = image;
    if (img == null) return;
    final sx = (width.isFinite && width > 0 ? width : _gbWidth) / _gbWidth;
    final sy =
        (arenaHeight.isFinite && arenaHeight > 0 ? arenaHeight : _gbArena) /
            _gbArena;
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;

    void draw(int tile, double x, double y, {bool flipX = false}) {
      if (y < -8 || y > _gbArena + 8) return;
      final col = tile % _tilesPerRow;
      final row = (tile / _tilesPerRow).floor();
      final src = Rect.fromLTWH(col * _tile, row * _tile, _tile, _tile);
      final dst = Rect.fromLTWH(x * sx, y * sy, _tile, _tile);
      if (flipX) {
        canvas.save();
        canvas.translate(dst.center.dx, dst.center.dy);
        canvas.scale(-1, 1);
        canvas.translate(-dst.center.dx, -dst.center.dy);
        canvas.drawImageRect(img, src, dst, paint);
        canvas.restore();
      } else {
        canvas.drawImageRect(img, src, dst, paint);
      }
    }

    final k = t.clamp(0.0, 1.0);
    switch (kind) {
      case Gen1ParticleKind.waterDroplets:
        // 32 tiras de gotas, deslocando na diagonal (Surf/Mist/Toxic).
        for (var i = 0; i < 48; i++) {
          final baseX = (i % 8) * 22.0;
          final baseY = (i ~/ 8) * 18.0;
          final x = (baseX + k * 88) % 176 - 8;
          final y = (baseY + k * 44) % 108 - 10;
          draw(_dropletTile, x, y);
        }
      case Gen1ParticleKind.petals:
        for (var i = 0; i < 20; i++) {
          final startX = (i * 53 % 160).toDouble();
          final y = (k * 120 + i * 17) % 130 - 16;
          final x = startX + sin(k * 8 + i) * 10;
          draw(_dropletTile, x, y, flipX: i.isOdd);
        }
      case Gen1ParticleKind.leaves:
        for (var i = 0; i < 3; i++) {
          final y = (k * 120 + i * 40) % 130 - 16;
          final x = 30.0 + i * 45 + sin(k * 6 + i * 2) * 14;
          draw(_leafTile, x, y, flipX: i.isOdd);
        }
      // Três bolas giram em espiral até o centro do alvo.
      case Gen1ParticleKind.spiralBalls:
        final center = playerAttacking
            ? const Offset(_gbWidth * 38 / 160, _gbArena * 64 / 98)
            : const Offset(_gbWidth * 124 / 160, _gbArena * 32 / 98);
        for (var i = 0; i < 3; i++) {
          final angle = k * 2 * pi * 2 + i * (2 * pi / 3);
          final radius = 42 * (1 - k * 0.85);
          final x = center.dx + cos(angle) * radius;
          final y = center.dy + sin(angle) * radius * 0.62;
          draw(_ballTile, x, y);
        }
      case Gen1ParticleKind.shootBalls:
        final baseX = playerAttacking ? 40.0 : 128.0;
        final baseY = playerAttacking ? 48.0 : 0.0;
        for (var i = 0; i < 5; i++) {
          final y = baseY + i * 8 - k * 60;
          draw(_ballTile, baseX, y);
        }
      case Gen1ParticleKind.shootManyBalls:
        final xs = playerAttacking
            ? const [16.0, 64.0, 40.0, 24.0, 56.0, 48.0]
            : const [96.0, 144.0, 120.0, 104.0, 136.0, 128.0];
        final baseY = playerAttacking ? 80.0 : 40.0;
        for (final x in xs) {
          for (var i = 0; i < 5; i++) {
            final y = baseY + i * 8 - k * 60;
            draw(_ballTile, x, y);
          }
        }
    }
  }

  @override
  bool shouldRepaint(covariant Gen1ParticlePainter old) =>
      old.kind != kind ||
      old.t != t ||
      old.playerAttacking != playerAttacking ||
      old.width != width ||
      old.arenaHeight != arenaHeight ||
      old.image != image;
}
