/// Widgets e estilos comuns no visual Game Boy Color (tela lógica 160x144).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../game/data.dart';
import '../game/models.dart';

class Gb {
  static const bg = Color(0xFFF8F8D8);
  static const ink = Color(0xFF202820);
  static const mid = Color(0xFF708860);
  static const shade = Color(0xFFD8E0B0);
  static const screenW = 160.0;
  static const screenH = 144.0;

  static const pixel = 'PixelifySans';
  static const fonts = ['monospace'];

  static TextStyle text(
          {double size = 8,
          Color color = ink,
          FontWeight w = FontWeight.w700}) =>
      TextStyle(
        fontFamily: pixel,
        fontFamilyFallback: fonts,
        fontSize: size.roundToDouble(),
        height: 1.2,
        color: color,
        fontWeight: w,
        letterSpacing: 0,
        decoration: TextDecoration.none,
      );
}

/// Escala qualquer conteúdo de 160x144 para o espaço disponível (10:9).
class GbScaled extends StatelessWidget {
  final Widget child;
  const GbScaled({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: Gb.screenW,
        height: Gb.screenH,
        child: DefaultTextStyle(style: Gb.text(), child: child),
      ),
    );
  }
}

class GbBox extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final Color color;
  const GbBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(3),
    this.color = Gb.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: Gb.ink, width: 2),
      ),
      child: child,
    );
  }
}

/// Barra de HP: verde > 50%, amarelo > 20%, vermelho abaixo.
class HpBar extends StatelessWidget {
  final double fraction;
  final double width;
  const HpBar({super.key, required this.fraction, this.width = 48});

  @override
  Widget build(BuildContext context) {
    final f = fraction.clamp(0.0, 1.0);
    final c = f > 0.5
        ? const Color(0xFF38B838)
        : f > 0.2
            ? const Color(0xFFE8C020)
            : const Color(0xFFE03030);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(Data.string('stat_hp', 'HP'), style: Gb.text(size: 6)),
      const SizedBox(width: 2),
      Container(
        width: width,
        height: 5,
        decoration: BoxDecoration(
            color: Gb.shade, border: Border.all(color: Gb.ink, width: 1)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(widthFactor: f, child: Container(color: c)),
      ),
    ]);
  }
}

class XpBar extends StatelessWidget {
  final int percent;
  final double width;
  const XpBar({super.key, required this.percent, this.width = 48});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(Data.string('stat_xp', 'XP'), style: Gb.text(size: 6)),
      const SizedBox(width: 2),
      Container(
        width: width,
        height: 3,
        decoration: BoxDecoration(
            color: Gb.shade, border: Border.all(color: Gb.ink, width: 1)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: (percent / 100).clamp(0.0, 1.0),
          child: Container(color: const Color(0xFF3068E0)),
        ),
      ),
    ]);
  }
}

/// Sprite pixel art sem suavização.
class PixelImage extends StatelessWidget {
  final String asset;
  final double size;

  /// Aplica a paleta alternativa da variante rara ("brilho").
  final bool shiny;

  const PixelImage(this.asset,
      {super.key, required this.size, this.shiny = false});

  static final ColorFilter _shinyFilter = _hueFilter(140);

  static ColorFilter _hueFilter(double degrees) {
    final a = degrees * math.pi / 180;
    final c = math.cos(a);
    final s = math.sin(a);
    return ColorFilter.matrix([
      0.213 + c * 0.787 - s * 0.213,
      0.715 - c * 0.715 - s * 0.715,
      0.072 - c * 0.072 + s * 0.928,
      0,
      0,
      0.213 - c * 0.213 + s * 0.143,
      0.715 + c * 0.285 + s * 0.140,
      0.072 - c * 0.072 - s * 0.283,
      0,
      0,
      0.213 - c * 0.213 - s * 0.787,
      0.715 - c * 0.715 + s * 0.715,
      0.072 + c * 0.928 + s * 0.072,
      0,
      0,
      0,
      0,
      0,
      1,
      0,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final img = Image.asset(
      asset,
      width: size,
      height: size,
      filterQuality: FilterQuality.none,
      isAntiAlias: false,
      errorBuilder: (_, __, ___) => SizedBox(width: size, height: size),
    );
    if (!shiny) return img;
    return ColorFiltered(colorFilter: _shinyFilter, child: img);
  }
}

/// Texto de uma linha que encolhe só o necessário para nunca ser cortado.
///
/// Diferente de `maxLines: 1` + `clip`, o texto inteiro permanece visível:
/// nomes longos no mesmo espaço são reduzidos em vez de perder letras.
class AutoFitText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final TextAlign? align;
  final Alignment alignment;
  final Color? color;

  const AutoFitText(
    this.text, {
    super.key,
    this.style,
    this.align,
    this.alignment = Alignment.centerLeft,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: Text(
        text,
        maxLines: 1,
        softWrap: false,
        textAlign: align,
        style: (style ?? Gb.text()).copyWith(color: color),
      ),
    );
  }
}

/// Cursor de menu desenhado em pixel art (seta para a direita).
///
/// Evita depender de glifos como `»`, que podem faltar na fonte e virar
/// quadrados pretos. Também serve de fallback quando o atlas não carregou.
class PixelCursor extends StatelessWidget {
  final double size;
  final Color color;
  const PixelCursor({super.key, this.size = 8, this.color = Gb.ink});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PixelCursorPainter(color)),
    );
  }
}

class _PixelCursorPainter extends CustomPainter {
  const _PixelCursorPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final paint = Paint()
      ..color = color
      ..isAntiAlias = false;
    final step = s / 8;
    canvas.drawRect(Rect.fromLTWH(2 * step, 1 * step, step, 6 * step), paint);
    canvas.drawRect(Rect.fromLTWH(3 * step, 2 * step, step, 4 * step), paint);
    canvas.drawRect(Rect.fromLTWH(4 * step, 3 * step, step, 2 * step), paint);
  }

  @override
  bool shouldRepaint(covariant _PixelCursorPainter old) => old.color != color;
}

/// Linha de lista com cursor ».
class MenuRow extends StatelessWidget {
  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback? onTap;
  final double height;
  const MenuRow({
    super.key,
    required this.label,
    required this.selected,
    this.enabled = true,
    this.onTap,
    this.height = 11,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Row(children: [
          SizedBox(
            width: 8,
            child: selected ? const PixelCursor(size: 7) : null,
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: Gb.text(color: enabled ? Gb.ink : Gb.mid),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Linha de volume estilo Game Boy: rótulo + barra de 8 passos.
class VolumeRow extends StatelessWidget {
  final String label;
  final bool selected;
  final double value;
  final VoidCallback? onTap;
  final double height;

  const VolumeRow({
    super.key,
    required this.label,
    required this.selected,
    required this.value,
    this.onTap,
    this.height = 11,
  });

  @override
  Widget build(BuildContext context) {
    final filled = (value.clamp(0.0, 1.0) * 8).round().clamp(0, 8);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Row(children: [
          SizedBox(
            width: 8,
            child: selected ? const PixelCursor(size: 7) : null,
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: Gb.text(size: 6.8),
              ),
            ),
          ),
          Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < 8; i++)
              Container(
                width: 3,
                height: 7,
                margin: const EdgeInsets.only(left: 1),
                decoration: BoxDecoration(
                  color: i < filled ? Gb.ink : Gb.shade,
                  border: Border.all(color: Gb.ink, width: 0.5),
                ),
              ),
          ]),
        ]),
      ),
    );
  }
}

String creatureLine(Creature c) =>
    '${c.name.toUpperCase()} ${Data.string('stat_level', 'Nv')}${c.level}';
String moveLabel(MoveSlot s) => s.move.name;

String typeLabel(ElementType t) => t.label;
