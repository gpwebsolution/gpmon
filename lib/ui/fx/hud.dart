/// HUD de batalha desenhado com `hud.png` e fonte bitmap `pixel_font.png`.
///
/// Os sprites vêm de `assets/data/fx_atlas.json` (imagens `hud` e
/// `pixel_font`) e são desenhados sem suavização, mantendo o look Game Boy.
library;

import 'dart:convert';
import 'dart:ui'
    show
        BlendMode,
        Canvas,
        Color,
        ColorFilter,
        FilterQuality,
        Image,
        Offset,
        Paint,
        Rect,
        Size,
        instantiateImageCodec;

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:flutter/widgets.dart' hide Image;

import '../../game/data/models.dart';
import '../gb.dart';
import 'atlas.dart';

class _Glyph {
  const _Glyph(this.x, this.y, this.w, this.h, this.advance);
  final int x, y, w, h, advance;
}

/// Fonte 5x7 embalada em células 8x8 (`assets/data/pixel_font.json`).
class PixelFont {
  PixelFont._();

  static const _path = 'assets/data/pixel_font.json';
  static final Map<String, _Glyph> _glyphs = {};
  static Image? _image;
  static int _cellW = 8, _cellH = 8;
  static bool _loaded = false;

  static bool get isLoaded => _loaded;

  static Future<void> load({AssetBundle? bundle}) async {
    if (_loaded) return;
    final b = bundle ?? rootBundle;
    final raw = await b.loadString(_path);
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    _cellW = (decoded['cellW'] as num?)?.toInt() ?? 8;
    _cellH = (decoded['cellH'] as num?)?.toInt() ?? 8;
    _glyphs.clear();
    final glyphs = decoded['glyphs'] as Map<String, dynamic>? ?? const {};
    glyphs.forEach((ch, value) {
      final m = value as Map<String, dynamic>;
      _glyphs[ch] = _Glyph(
        (m['x'] as num).toInt(),
        (m['y'] as num).toInt(),
        (m['w'] as num?)?.toInt() ?? _cellW,
        (m['h'] as num?)?.toInt() ?? _cellH,
        (m['advance'] as num?)?.toInt() ?? 6,
      );
    });
    final imagePath = decoded['image'] as String?;
    if (imagePath != null) {
      final data = await b.load(imagePath);
      final codec = await instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );
      _image = (await codec.getNextFrame()).image;
    }
    _loaded = true;
  }

  static void reset() {
    _glyphs.clear();
    _image = null;
    _loaded = false;
  }

  static _Glyph? _glyph(String ch) {
    final direct = _glyphs[ch];
    if (direct != null) return direct;
    final upper = _fold(ch);
    return _glyphs[upper];
  }

  static String _fold(String ch) {
    const map = {
      'Á': 'A',
      'À': 'A',
      'Â': 'A',
      'Ã': 'A',
      'Ä': 'A',
      'É': 'E',
      'È': 'E',
      'Ê': 'E',
      'Ë': 'E',
      'Í': 'I',
      'Ì': 'I',
      'Î': 'I',
      'Ï': 'I',
      'Ó': 'O',
      'Ò': 'O',
      'Ô': 'O',
      'Õ': 'O',
      'Ö': 'O',
      'Ú': 'U',
      'Ù': 'U',
      'Û': 'U',
      'Ü': 'U',
      'Ç': 'C',
    };
    final c = ch.toUpperCase();
    return map[c] ?? c;
  }

  static double textWidth(String text, {double scale = 1}) {
    var w = 0.0;
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      final g = _glyph(ch);
      if (g == null) {
        if (ch == ' ') w += 6;
        continue;
      }
      w += g.advance;
    }
    return w * scale;
  }

  static Widget buildText(
    String text, {
    double scale = 1,
    Color color = Gb.ink,
    double? maxWidth,
  }) {
    if (!_loaded || _image == null) {
      return Text(text, style: Gb.text(size: 7 * scale, color: color));
    }
    final width = maxWidth ?? textWidth(text, scale: scale);
    return SizedBox(
      width: width,
      height: _cellH * scale,
      child: CustomPaint(
        painter: _PixelTextPainter(text, scale, color, maxWidth),
      ),
    );
  }
}

class _PixelTextPainter extends CustomPainter {
  _PixelTextPainter(this.text, this.scale, this.color, this.maxWidth);
  final String text;
  final double scale;
  final Color color;
  final double? maxWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final image = PixelFont._image;
    if (image == null) return;
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none
      ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
    var x = 0.0;
    for (final rune in text.runes) {
      final ch = String.fromCharCode(rune);
      final g = PixelFont._glyph(ch);
      if (g == null) {
        if (ch == ' ') x += 6 * scale;
        continue;
      }
      final w = g.advance * scale;
      if (maxWidth != null && x + w > maxWidth! + 0.01) break;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(
            g.x.toDouble(), g.y.toDouble(), g.w.toDouble(), g.h.toDouble()),
        Rect.fromLTWH(x, 0, _scaledWidth(g, scale), PixelFont._cellH * scale),
        paint,
      );
      x += w;
    }
  }

  double _scaledWidth(_Glyph g, double scale) => g.w * scale;

  @override
  bool shouldRepaint(covariant _PixelTextPainter old) =>
      old.text != text ||
      old.scale != scale ||
      old.color != color ||
      old.maxWidth != maxWidth;
}

/// Texto no HUD usando [PixelFont].
class PixelText extends StatelessWidget {
  const PixelText(
    this.text, {
    super.key,
    this.scale = 1,
    this.color = Gb.ink,
    this.maxWidth,
  });

  final String text;
  final double scale;
  final Color color;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) =>
      PixelFont.buildText(text, scale: scale, color: color, maxWidth: maxWidth);
}

/// Paleta neutra do HUD de batalha (creme/quente, sem tom esverdeado).
class HudColors {
  HudColors._();

  static const bg = Gb.bg;
  static const selected = Gb.shade;
  static const track = Color(0xFFE8DFC8);
  static const muted = Gb.mid;
}

/// Caixa 9-slice montada com os sprites `hud_box_*`.
class HudBox extends StatelessWidget {
  const HudBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(4),
    this.color,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _HudBoxPainter(color),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _HudBoxPainter extends CustomPainter {
  _HudBoxPainter(this.color);
  final Color? color;

  void _draw(Canvas canvas, String sprite, Rect dst) {
    final s = FxAtlas.maybe(sprite);
    final img = s == null ? null : FxAtlas.decodedImage(s.image);
    if (s == null || img == null) return;
    canvas.drawImageRect(
      img,
      s.frameRect(0),
      dst,
      Paint()
        ..isAntiAlias = false
        ..filterQuality = FilterQuality.none,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fill = Paint()..color = color ?? HudColors.bg;
    canvas.drawRect(Offset.zero & size, fill);
    if (size.width < 16 || size.height < 16) {
      _draw(canvas, 'hud_box_c', Offset.zero & size);
      return;
    }
    const q = 8.0;
    final w = size.width, h = size.height;
    _draw(canvas, 'hud_box_c', Rect.fromLTWH(q, q, w - 2 * q, h - 2 * q));
    _draw(canvas, 'hud_box_t', Rect.fromLTWH(q, 0, w - 2 * q, q));
    _draw(canvas, 'hud_box_b', Rect.fromLTWH(q, h - q, w - 2 * q, q));
    _draw(canvas, 'hud_box_l', Rect.fromLTWH(0, q, q, h - 2 * q));
    _draw(canvas, 'hud_box_r', Rect.fromLTWH(w - q, q, q, h - 2 * q));
    _draw(canvas, 'hud_box_tl', const Rect.fromLTWH(0, 0, q, q));
    _draw(canvas, 'hud_box_tr', Rect.fromLTWH(w - q, 0, q, q));
    _draw(canvas, 'hud_box_bl', Rect.fromLTWH(0, h - q, q, q));
    _draw(canvas, 'hud_box_br', Rect.fromLTWH(w - q, h - q, q, q));
  }

  @override
  bool shouldRepaint(covariant _HudBoxPainter old) => old.color != color;
}

/// Sprite da barra de HP conforme a fração: verde >50%, amarelo >20%,
/// vermelho no restante.
String hpBarSpriteFor(double fraction) {
  final f = fraction.clamp(0.0, 1.0);
  if (f <= 0.2) return 'hud_hp_red';
  if (f <= 0.5) return 'hud_hp_yellow';
  return 'hud_hp_green';
}

/// Barra de HP/EXP com sprites `hud_hp_*` / `hud_exp_*`.
class HudBar extends StatelessWidget {
  const HudBar({
    super.key,
    required this.fraction,
    required this.width,
    this.height = 8,
    this.exp = false,
  });

  final double fraction;
  final double width;
  final double height;
  final bool exp;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _HudBarPainter(
          fraction: fraction.clamp(0.0, 1.0),
          exp: exp,
          height: height,
        ),
      ),
    );
  }
}

class _HudBarPainter extends CustomPainter {
  _HudBarPainter({
    required this.fraction,
    required this.exp,
    required this.height,
  });

  final double fraction;
  final bool exp;
  final double height;

  String get _prefix {
    if (exp) return 'hud_exp';
    return hpBarSpriteFor(fraction);
  }

  void _draw(Canvas canvas, String sprite, Rect dst) {
    final s = FxAtlas.maybe(sprite);
    final img = s == null ? null : FxAtlas.decodedImage(s.image);
    if (s == null || img == null) return;
    canvas.drawImageRect(
      img,
      s.frameRect(0),
      dst,
      Paint()
        ..isAntiAlias = false
        ..filterQuality = FilterQuality.none,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.height / 8;
    final cap = 8 * scale;
    if (size.width <= cap * 2) {
      final p = Paint()..color = HudColors.track;
      canvas.drawRect(Offset.zero & size, p);
      return;
    }
    _draw(canvas, '${_prefix}_left', Rect.fromLTWH(0, 0, cap, size.height));
    _draw(canvas, '${_prefix}_right',
        Rect.fromLTWH(size.width - cap, 0, cap, size.height));
    final trackW = size.width - 2 * cap;
    _draw(canvas, '${_prefix}_mid', Rect.fromLTWH(cap, 0, trackW, size.height));
    // O trilho (left/mid/right) é vazio; o preenchimento corre por dentro da
    // moldura (1px de borda de cada lado) e encolhe/cresce com a fração,
    // sempre em passos de pixel do HUD (look Game Boy). Com HP > 0 sobra ao
    // menos 1px visível, para a barra nunca parecer "zerada" com a criatura viva.
    final unit = scale;
    final inner = size.width - 2 * unit;
    var fillW = (inner * fraction / unit).round() * unit;
    if (fraction > 0 && fillW < unit) fillW = unit;
    if (fillW > inner) fillW = inner;
    if (fillW > 0.01) {
      _draw(canvas, '${_prefix}_fill',
          Rect.fromLTWH(unit, 0, fillW, size.height));
    }
  }

  @override
  bool shouldRepaint(covariant _HudBarPainter old) =>
      old.fraction != fraction || old.exp != exp || old.height != height;
}

/// Ícone de status (`hud_status_*`).
class HudStatusIcon extends StatelessWidget {
  const HudStatusIcon(this.status, {super.key, this.size = 8});

  final Status status;
  final double size;

  static const _names = {
    Status.poison: 'hud_status_psn',
    Status.toxic: 'hud_status_psn',
    Status.burn: 'hud_status_brn',
    Status.paralysis: 'hud_status_par',
    Status.sleep: 'hud_status_slp',
    Status.freeze: 'hud_status_frz',
  };

  @override
  Widget build(BuildContext context) {
    final name = _names[status];
    if (name == null || FxAtlas.maybe(name) == null) {
      return const SizedBox.shrink();
    }
    return FxSpriteView(name: name, width: size, height: size);
  }
}

/// Cursor de menu do HUD (`hud_cursor_right`).
class HudCursor extends StatelessWidget {
  const HudCursor({super.key, this.size = 8, this.open = false});

  final double size;
  final bool open;

  @override
  Widget build(BuildContext context) {
    final name = open ? 'hud_cursor_right_open' : 'hud_cursor_right';
    if (FxAtlas.maybe(name) == null) {
      return PixelCursor(size: size);
    }
    return FxSpriteView(name: name, width: size, height: size);
  }
}
