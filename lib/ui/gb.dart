/// Widgets e estilos comuns no visual Game Boy Color (tela lógica 160x144).
library;

import 'package:flutter/material.dart';
import '../game/data.dart';
import '../game/models.dart';
import 'fx/palette.dart';
import 'fx/palette_image.dart';
import 'fx/red_font.dart';

// Cores e fontes padrão do visual Game Boy.
class Gb {
  static const bg = Color(0xFFFFF8E8);
  static const ink = Color(0xFF1E1B18);
  static const mid = Color(0xFF6E655A);
  static const shade = Color(0xFFF0E4CC);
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
  // Redimensiona a tela 160x144 para caber no espaço.
  Widget build(BuildContext context) {
    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: Gb.screenW,
          height: Gb.screenH,
          child: DefaultTextStyle(style: Gb.text(), child: child),
        ),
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
        color: PaletteService.colorOf(context, color),
        border: Border.all(
          color: PaletteService.colorOf(context, Gb.ink),
          width: 2,
        ),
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
    // Escolhe a cor da barra conforme a vida restante.
    final gb = PaletteModeScope.of(context) == PaletteMode.gb;
    final c = gb
        ? GbTones.list[f > 0.5
            ? 2
            : f > 0.2
                ? 1
                : 3]
        : f > 0.5
            ? const Color(0xFF38B838)
            : f > 0.2
                ? const Color(0xFFE8C020)
                : const Color(0xFFE03030);
    final border = PaletteService.colorOf(context, Gb.ink);
    return Row(mainAxisSize: MainAxisSize.min, children: [
      RedText(Data.string('stat_hp', 'HP'), style: Gb.text(size: 6)),
      const SizedBox(width: 2),
      Container(
        width: width,
        height: 5,
        decoration: BoxDecoration(
            color: PaletteService.colorOf(context, Gb.shade),
            border: Border.all(color: border, width: 1)),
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
      RedText(Data.string('stat_xp', 'XP'), style: Gb.text(size: 6)),
      const SizedBox(width: 2),
      Container(
        width: width,
        height: 3,
        decoration: BoxDecoration(
            color: PaletteService.colorOf(context, Gb.shade),
            border: Border.all(
                color: PaletteService.colorOf(context, Gb.ink), width: 1)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: (percent / 100).clamp(0.0, 1.0),
          child: Container(
              color: PaletteService.colorOf(context, const Color(0xFF3068E0))),
        ),
      ),
    ]);
  }
}

/// Sprite pixel art sem suavização.
class PixelImage extends StatelessWidget {
  final String asset;
  final double size;

  /// Paleta de 4 tons do modo COR. Nula = asset original (itens/UI/v1).
  final List<Color>? palette;

  const PixelImage(this.asset, {super.key, required this.size, this.palette});

  @override
  Widget build(BuildContext context) {
    final p = palette;
    // Usa paleta limitada no modo Game Boy ou COR.
    final gb = PaletteModeScope.of(context) == PaletteMode.gb;
    if (p != null || gb) {
      return PaletteImage(
        asset: asset,
        size: size,
        palette: gb ? GbTones.list : p!,
      );
    }
    return Image.asset(
      asset,
      width: size,
      height: size,
      filterQuality: FilterQuality.none,
      isAntiAlias: false,
      errorBuilder: (_, __, ___) => SizedBox(width: size, height: size),
    );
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
  // Encolhe o texto para caber sem cortar letras.
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: alignment,
      child: RedText(
        text,
        maxLines: 1,
        softWrap: false,
        textAlign: align ?? TextAlign.left,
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
      child: CustomPaint(
        painter: _PixelCursorPainter(
          PaletteService.colorOf(context, color),
        ),
      ),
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
                child: RedText(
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
    // Calcula quantos blocos da barra ficam preenchidos.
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
              child: RedText(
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
                  color: PaletteService.colorOf(
                      context, i < filled ? Gb.ink : Gb.shade),
                  border: Border.all(
                    color: PaletteService.colorOf(context, Gb.ink),
                    width: 0.5,
                  ),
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

/// Status curto do Red (`OK` quando saudável), usado no time e no resumo.
String statusLabel(Status status) =>
    status == Status.none ? Data.string('status_ok', 'OK') : status.short;

/// Etiqueta de tipo colorida com contraste automático (modo COR).
class TypeBadge extends StatelessWidget {
  final ElementType type;
  final double fontSize;
  const TypeBadge(this.type, {super.key, this.fontSize = 6});

  @override
  Widget build(BuildContext context) {
    final gb = PaletteModeScope.of(context) == PaletteMode.gb;
    final bg = PaletteService.colorOf(context, type.color);
    final fg = gb
        ? (PaletteService.toneIndexFor(type.color) <= 1
            ? GbTones.darkest
            : GbTones.lightest)
        : (type.color.computeLuminance() > 0.42 ? Gb.ink : Colors.white);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 0.5),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(
            color: PaletteService.colorOf(context, Gb.ink), width: 1),
      ),
      child: RedText(
        type.label,
        maxLines: 1,
        softWrap: false,
        style: Gb.text(size: fontSize, color: fg),
      ),
    );
  }
}
