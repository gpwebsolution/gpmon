/// Borda de caixa de texto gerada com os glifos de `gfx/font` do Red
/// (`TextBoxBorder` em `home/text.asm`): cantos `┌─┐│└┘` em tiles de 8x8.
library;

import 'package:flutter/material.dart';
import 'fx/palette.dart';
import 'fx/red_font.dart';
import 'gb.dart';

class RedTextBoxBorder extends StatelessWidget {
  final int tilesW;
  final int tilesH;
  final Widget? child;

  const RedTextBoxBorder({
    super.key,
    required this.tilesW,
    required this.tilesH,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final style = Gb.text(size: 8);
    final w = tilesW * 8.0;
    final h = tilesH * 8.0;
    final middle = tilesH - 2;
    final innerCols = tilesW - 2;
    // Empilha fundo, conteúdo e borda na ordem correta.
    return SizedBox(
      width: w,
      height: h,
      child: Stack(children: [
        Positioned.fill(
          child: ColoredBox(
            color: PaletteService.colorOf(context, Gb.bg),
          ),
        ),
        // Coloca o conteúdo acima do fundo colorido.
        if (child != null) Positioned.fill(child: child!),
        Positioned(
          left: 0,
          top: 0,
          child: RedText('┌${'─' * innerCols}┐', style: style),
        ),
        // Desenha as laterais esquerda e direita linha a linha.
        for (var row = 1; row <= middle; row++) ...[
          Positioned(
            left: 0,
            top: row * 8.0,
            child: RedText('│', style: style),
          ),
          Positioned(
            left: (tilesW - 1) * 8.0,
            top: row * 8.0,
            child: RedText('│', style: style),
          ),
        ],
        Positioned(
          left: 0,
          top: (tilesH - 1) * 8.0,
          child: RedText('└${'─' * innerCols}┘', style: style),
        ),
      ]),
    );
  }
}
