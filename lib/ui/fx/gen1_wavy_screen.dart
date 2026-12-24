/// Distorção por scanline de `SE_WAVY_SCREEN` (Psychic/Psywave/Night Shade).
///
/// Reproduz `AnimationWavyScreen` de `engine/battle/animations.asm`: a cada
/// quadro a tabela `WavyScreenLineOffsets` (32 linhas, deslocamento de -2 a
/// +2 pixels) desce uma scanline, por 255 quadros (`ld c, $ff`). O quadro é
/// rasterizado uma vez e repintado em faixas horizontais deslocadas.
library;

import 'dart:math';

import 'dart:ui';
import 'package:flutter/widgets.dart' show CustomPainter, EdgeInsets, Size;

/// `WavyScreenLineOffsets` do Red, sem o terminador `$80`.
const List<int> gen1WavyLineOffsets = [
  0, 0, 0, 0, 0, 1, 1, 1, 2, 2, 2, 2, 2, 1, 1, 1, //
  0, 0, 0, 0, 0, -1, -1, -1, -2, -2, -2, -2, -2, -1, -1, -1, //
];

/// Deslocamento horizontal (em pixels do GB) da scanline [line] no quadro
/// [frame]; a tabela avança uma posição por quadro.
int gen1WavyOffset(int line, int frame) =>
    gen1WavyLineOffsets[(frame + line) % gen1WavyLineOffsets.length];

// Pinta a tela em faixas deslocadas para criar a ondulação.
class Gen1WavyScreenPainter extends CustomPainter {
  Gen1WavyScreenPainter({
    required this.image,
    required this.frame,
    required this.width,
    required this.arenaHeight,
    required this.scale,
    required this.padding,
  });

  final Image image;
  final int frame;

  /// Largura lógica do quadro de batalha (o Red usa 160).
  final double width;

  /// Altura lógica da arena (área acima do menu).
  final double arenaHeight;

  /// Fator entre o espaço lógico da cena e os pixels lógicos da tela.
  final double scale;

  /// Padding seguro da tela no momento da captura.
  final EdgeInsets padding;

  static const double _gbWidth = 160;
  static const double _gbArena = 98;

  @override
  // Agrupa linhas com o mesmo deslocamento para desenhar menos faixas.
  void paint(Canvas canvas, Size size) {
    final img = image;
    if (img.width <= 0 || img.height <= 0) return;
    final w = width.isFinite && width > 0 ? width : size.width;
    final arena =
        arenaHeight.isFinite && arenaHeight > 0 ? arenaHeight : size.height;
    final s = scale.isFinite && scale > 0 ? scale : 1;
    final sx = w / _gbWidth;
    final contentW = w * s;
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;

    final rows = arena.ceil();
    var row = 0;
    while (row < rows) {
      final line = (row * _gbArena / arena).floor();
      final offset = gen1WavyOffset(line, frame);
      var end = row + 1;
      while (end < rows) {
        final nextLine = (end * _gbArena / arena).floor();
        if (gen1WavyOffset(nextLine, frame) != offset) break;
        end++;
      }
      final top = row.toDouble();
      final bottom = min(end.toDouble(), arena);
      final bandH = bottom - top;
      final srcTop = padding.top + top * s;
      final srcH = bandH * s;
      final src = Rect.fromLTWH(padding.left, srcTop, contentW, srcH);
      final dx = offset * sx;
      canvas.drawImageRect(
        img,
        src,
        Rect.fromLTWH(dx, top, w, bandH),
        paint,
      );
      // O BG do GB é maior que a tela; nas bordas colapsamos a coluna da
      // ponta para não abrir faixa transparente.
      final edgeW = min(s, img.width.toDouble()).toDouble();
      // Repete a borda para não deixar buraco quando a faixa desloca.
      if (dx > 0) {
        canvas.drawImageRect(
          img,
          Rect.fromLTWH(padding.left, srcTop, edgeW, srcH),
          Rect.fromLTWH(0, top, dx, bandH),
          paint,
        );
      } else if (dx < 0) {
        canvas.drawImageRect(
          img,
          Rect.fromLTWH(
            padding.left + contentW - edgeW,
            srcTop,
            edgeW,
            srcH,
          ),
          Rect.fromLTWH(w + dx, top, -dx, bandH),
          paint,
        );
      }
      row = end;
    }
  }

  @override
  // Redesenha quando imagem, quadro ou medidas mudam.
  bool shouldRepaint(covariant Gen1WavyScreenPainter old) =>
      old.image != image ||
      old.frame != frame ||
      old.width != width ||
      old.arenaHeight != arenaHeight ||
      old.scale != scale ||
      old.padding != padding;
}
