/// Fonte bitmap do Pokémon Red para toda a UI do jogo.
///
/// O atlas `assets/images/ui/font_red.png` (células 8×8, glifos brancos com
/// alpha) e o manifesto `assets/data/font_red.json` são gerados por
/// `tools/build_red_font.py` a partir de `gfx/font/*.png` do `pret/pokered`.
/// O desenho é sempre em escala inteira, sem suavização: em 160×144 um glifo
/// ocupa exatamente 8×8 pixels lógicos.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui'
    show
        BlendMode,
        Color,
        ColorFilter,
        FilterQuality,
        Image,
        Paint,
        Rect,
        Size,
        instantiateImageCodec;

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter/widgets.dart' hide Image;

import 'palette.dart';

// Retângulo e avanço de um caractere no atlas da fonte.
class RedGlyph {
  const RedGlyph(this.x, this.y, this.w, this.h, this.advance);
  final int x, y, w, h, advance;
}

// Carrega o manifesto e desenha textos usando glifos bitmap.
class RedFont {
  RedFont._();

  static const path = 'assets/data/font_red.json';
  static final Map<String, RedGlyph> _glyphs = {};
  static Image? _image;
  static int cellW = 8, cellH = 8, lineHeight = 8;
  static bool _loaded = false;

  static bool get isLoaded => _loaded && _image != null;

  // Lê o JSON, carrega a imagem e monta o mapa de glifos.
  static Future<void> load({AssetBundle? bundle}) async {
    if (_loaded) return;
    final b = bundle ?? rootBundle;
    final raw = await b.loadString(path);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    cellW = (decoded['cellW'] as num?)?.toInt() ?? 8;
    cellH = (decoded['cellH'] as num?)?.toInt() ?? 8;
    lineHeight = (decoded['lineHeight'] as num?)?.toInt() ?? cellH;
    _glyphs.clear();
    final glyphs = decoded['glyphs'] as Map<String, dynamic>? ?? const {};
    glyphs.forEach((ch, value) {
      final m = value as Map<String, dynamic>;
      _glyphs[ch] = RedGlyph(
        (m['x'] as num).toInt(),
        (m['y'] as num).toInt(),
        (m['w'] as num?)?.toInt() ?? cellW,
        (m['h'] as num?)?.toInt() ?? cellH,
        (m['advance'] as num?)?.toInt() ?? cellW,
      );
    });
    final imagePath =
        decoded['image'] as String? ?? 'assets/images/ui/font_red.png';
    final data = await b.load(imagePath);
    final codec = await instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
    _image = (await codec.getNextFrame()).image;
    _loaded = true;
  }

  static void reset() {
    _glyphs.clear();
    _image = null;
    _loaded = false;
  }

  static bool hasGlyph(String ch) => _glyphs.containsKey(ch);

  static RedGlyph? glyphFor(String ch) {
    final direct = _glyphs[ch];
    if (direct != null) return direct;
    final folded = _fold(ch);
    if (folded != null) return _glyphs[folded];
    return _glyphs['?'];
  }

  static String? _fold(String ch) {
    final c = ch.toUpperCase();
    final idx = 'ÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ'.indexOf(c);
    if (idx < 0) return null;
    return 'AAAAAEEEEIIIIOOOOOUUUUCN'[idx];
  }

  static int glyphAdvance(String ch, {double scale = 1}) {
    if (ch == ' ') return (cellW * scale).round();
    final g = glyphFor(ch);
    if (g == null) return (cellW * scale).round();
    return (g.advance * scale).round();
  }

  static int textWidth(String text, {double scale = 1}) {
    var w = 0;
    for (final rune in text.runes) {
      w += glyphAdvance(String.fromCharCode(rune), scale: scale);
    }
    return w;
  }

  /// Quebra [text] em linhas que cabem em [maxWidth] pixels lógicos.
  static List<String> wrap(
    String text, {
    required double maxWidth,
    double scale = 1,
    int? maxLines,
  }) {
    final width = maxWidth <= 0 ? cellW * scale : maxWidth;
    final maxChars = math.max(1, (width / (cellW * scale)).floor());
    final out = <String>[];
    for (final paragraph in text.split('\n')) {
      if (paragraph.isEmpty) {
        out.add('');
        continue;
      }
      final words = paragraph.split(RegExp(r'\s+'));
      var line = '';
      for (final word in words) {
        if (word.isEmpty) continue;
        final candidate = line.isEmpty ? word : '$line $word';
        if (candidate.length <= maxChars) {
          line = candidate;
          continue;
        }
        if (line.isNotEmpty) out.add(line);
        line = '';
        var rest = word;
        while (rest.length > maxChars) {
          out.add(rest.substring(0, maxChars));
          rest = rest.substring(maxChars);
        }
        line = rest;
      }
      if (line.isNotEmpty) out.add(line);
    }
    if (out.isEmpty) out.add('');
    if (maxLines != null && out.length > maxLines) {
      final kept = out.take(math.max(1, maxLines)).toList();
      final last = kept.removeLast();
      kept.add(last.length >= maxChars
          ? '${last.substring(0, math.max(0, maxChars - 1))}…'
          : '$last…');
      return kept;
    }
    return out;
  }

  static double _scaleFor(double? fontSize) {
    if (fontSize == null || fontSize <= 11) return 1;
    if (fontSize <= 19) return 2;
    return (fontSize / 8).round().clamp(2, 8).toDouble();
  }

  static Widget buildText(
    String text, {
    double scale = 1,
    Color color = const Color(0xFF1E1B18),
    double? maxWidth,
    int? maxLines,
    TextAlign align = TextAlign.left,
  }) {
    if (!isLoaded) {
      return Text(
        text,
        maxLines: maxLines,
        softWrap: true,
        textAlign: align,
        style: TextStyle(
          color: color,
          fontSize: 8 * scale,
          height: 1,
          fontFamily: 'PixelifySans',
          fontFamilyFallback: const ['monospace'],
        ),
      );
    }
    return _RedTextBox(
      text: text,
      scale: scale,
      color: color,
      align: align,
      maxWidth: maxWidth,
    );
  }
}

// Widget de baixo nível que entrega o texto ao renderizador.
class _RedTextBox extends LeafRenderObjectWidget {
  const _RedTextBox({
    required this.text,
    required this.scale,
    required this.color,
    required this.align,
    required this.maxWidth,
  });

  final String text;
  final double scale;
  final Color color;
  final TextAlign align;
  final double? maxWidth;

  @override
  _RenderRedTextBox createRenderObject(BuildContext context) =>
      _RenderRedTextBox(text, scale, color, align, maxWidth);

  @override
  void updateRenderObject(
      BuildContext context, _RenderRedTextBox renderObject) {
    renderObject
      ..text = text
      ..scale = scale
      ..color = color
      ..align = align
      ..maxWidth = maxWidth;
  }
}

// Calcula medidas, quebra linhas e pinta cada glifo na tela.
class _RenderRedTextBox extends RenderBox {
  _RenderRedTextBox(
    this._text,
    this._scale,
    this._color,
    this._align,
    this._maxWidth,
  );

  String _text;
  double _scale;
  Color _color;
  TextAlign _align;
  double? _maxWidth;
  List<String> _lines = const [''];

  set text(String v) {
    if (v == _text) return;
    _text = v;
    markNeedsLayout();
  }

  set scale(double v) {
    if (v == _scale) return;
    _scale = v;
    markNeedsLayout();
  }

  set color(Color v) {
    if (v == _color) return;
    _color = v;
    markNeedsPaint();
  }

  set align(TextAlign v) {
    if (v == _align) return;
    _align = v;
    markNeedsPaint();
  }

  set maxWidth(double? v) {
    if (v == _maxWidth) return;
    _maxWidth = v;
    markNeedsLayout();
  }

  double _naturalWidth(String text) {
    var maxW = 0.0;
    for (final line in text.split('\n')) {
      final w = RedFont.textWidth(line, scale: _scale).toDouble();
      if (w > maxW) maxW = w;
    }
    return maxW;
  }

  double _heightFor(String text, double width) {
    final lines = _wrap(text, width);
    return math.max(1, lines.length) * RedFont.lineHeight * _scale;
  }

  List<String> _wrap(String text, double width) {
    if (text.contains('\n')) {
      return RedFont.wrap(text, maxWidth: width, scale: _scale);
    }
    final natural = RedFont.textWidth(text, scale: _scale).toDouble();
    if (natural <= width + 0.01) return <String>[text];
    return RedFont.wrap(text, maxWidth: width, scale: _scale);
  }

  double _resolveWidth(BoxConstraints constraints) {
    final natural = _naturalWidth(_text);
    if (_maxWidth != null) {
      final w = _maxWidth as double;
      return constraints.hasBoundedWidth
          ? math.min(w, constraints.maxWidth)
          : w;
    }
    if (constraints.hasBoundedWidth && natural > constraints.maxWidth) {
      return constraints.maxWidth;
    }
    return natural;
  }

  @override
  void performLayout() {
    final width = _resolveWidth(constraints);
    _lines = _wrap(_text, width);
    final height = math.max(1, _lines.length) * RedFont.lineHeight * _scale;
    size = constraints.constrain(Size(math.max(width, 1), height));
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    var best = 0.0;
    for (final word in _text.split(RegExp(r'\s+'))) {
      final w = RedFont.textWidth(word, scale: _scale).toDouble();
      if (w > best) best = w;
    }
    return best;
  }

  @override
  double computeMaxIntrinsicWidth(double height) => _naturalWidth(_text);

  @override
  double computeMinIntrinsicHeight(double width) {
    final w = _maxWidth != null ? math.min(_maxWidth as double, width) : width;
    return _heightFor(_text, w <= 0 ? 1 : w);
  }

  @override
  double computeMaxIntrinsicHeight(double width) =>
      computeMinIntrinsicHeight(width);

  // Percorre as linhas e desenha cada caractere na posição alinhada.
  @override
  void paint(PaintingContext context, Offset offset) {
    final image = RedFont._image;
    if (image == null) return;
    final canvas = context.canvas;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none
      ..colorFilter = ColorFilter.mode(_color, BlendMode.srcIn);
    final step = RedFont.lineHeight * _scale;
    for (var li = 0; li < _lines.length; li++) {
      final line = _lines[li];
      final lineWidth = RedFont.textWidth(line, scale: _scale).toDouble();
      var x = switch (_align) {
        TextAlign.center => math.max(0.0, (size.width - lineWidth) / 2),
        TextAlign.right ||
        TextAlign.end =>
          math.max(0.0, size.width - lineWidth),
        _ => 0.0,
      };
      final y = li * step;
      for (final rune in line.runes) {
        final ch = String.fromCharCode(rune);
        final g = RedFont.glyphFor(ch);
        if (g == null) {
          x += RedFont.cellW * _scale;
          continue;
        }
        if (ch != ' ') {
          canvas.drawImageRect(
            image,
            Rect.fromLTWH(
                g.x.toDouble(), g.y.toDouble(), g.w.toDouble(), g.h.toDouble()),
            Rect.fromLTWH(x, y, g.w * _scale, g.h * _scale),
            paint,
          );
        }
        x += g.advance * _scale;
      }
    }
    canvas.restore();
  }
}

/// Texto bitmap do Red, com escala inteira e quebra por pixels.
///
/// Aceita `style` para substituir `Text(...)` com o mínimo de alterações:
/// o tamanho lógico é convertido para escala inteira (≤11 → 1×, ≤19 → 2×).
class RedText extends StatelessWidget {
  const RedText(
    this.text, {
    super.key,
    this.style,
    this.scale,
    this.color,
    this.maxWidth,
    this.maxLines,
    this.textAlign = TextAlign.left,
    this.softWrap,
    this.overflow,
    this.width,
    this.semanticsLabel,
    this.textHeightBehavior,
    this.textWidthBasis,
    this.textDirection,
    this.locale,
    this.selectionColor,
  });

  final String text;
  final TextStyle? style;
  final double? scale;
  final Color? color;
  final double? maxWidth;
  final int? maxLines;
  final TextAlign textAlign;
  final bool? softWrap;
  final TextOverflow? overflow;
  final double? width;
  final String? semanticsLabel;
  final Object? textHeightBehavior;
  final Object? textWidthBasis;
  final TextDirection? textDirection;
  final Locale? locale;
  final Color? selectionColor;

  @override
  Widget build(BuildContext context) {
    final s = scale ?? RedFont._scaleFor(style?.fontSize);
    final c = PaletteService.colorOf(
      context,
      color ?? style?.color ?? const Color(0xFF1E1B18),
    );
    if (!RedFont.isLoaded) {
      final base = style ??
          TextStyle(
            color: c,
            fontSize: 8 * s,
            height: 1,
            fontFamily: 'PixelifySans',
            fontFamilyFallback: const ['monospace'],
          );
      return Text(
        text,
        style: base.copyWith(color: c),
        textAlign: textAlign,
        maxLines: maxLines,
        softWrap: softWrap,
        overflow: overflow,
      );
    }
    final label = semanticsLabel ?? text;
    final box = _RedTextBox(
      text: text,
      scale: s,
      color: c,
      align: textAlign,
      maxWidth: width ?? maxWidth,
    );
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          box,
          Positioned.fill(
            child: ExcludeSemantics(
              child: Opacity(
                opacity: 0,
                child: Text(
                  text,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.clip,
                  style: const TextStyle(fontSize: 1, height: 1),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
