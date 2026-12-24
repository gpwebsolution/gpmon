/// HUD de batalha desenhado com `hud.png`.
///
/// Os sprites vêm de `assets/data/fx_atlas.json` (imagem `hud`) e são
/// desenhados sem suavização, mantendo o look Game Boy.
library;

import 'package:flutter/widgets.dart';

import '../../game/data/models.dart';
import '../gb.dart';
import 'atlas.dart';
import 'palette.dart';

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
      painter: _HudBoxPainter(
        PaletteService.colorOf(context, color ?? HudColors.bg),
        PaletteModeScope.of(context) == PaletteMode.gb,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

// Desenha a caixa 9-slice com nove peças do atlas.
class _HudBoxPainter extends CustomPainter {
  _HudBoxPainter(this.color, this.gb);
  final Color color;
  final bool gb;

  void _draw(Canvas canvas, String sprite, Rect dst) {
    final s = FxAtlas.maybe(sprite);
    final img = s == null ? null : FxAtlas.decodedImage(s.image, gb: gb);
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
    // Preenche o fundo e depois desenha as bordas e cantos.
    final fill = Paint()..color = color;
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
  bool shouldRepaint(covariant _HudBoxPainter old) =>
      old.color != color || old.gb != gb;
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
          track: PaletteService.colorOf(context, HudColors.track),
          gb: PaletteModeScope.of(context) == PaletteMode.gb,
        ),
      ),
    );
  }
}

// Desenha a barra em três partes e o preenchimento interno.
class _HudBarPainter extends CustomPainter {
  _HudBarPainter({
    required this.fraction,
    required this.exp,
    required this.height,
    required this.track,
    required this.gb,
  });

  final double fraction;
  final bool exp;
  final double height;
  final Color track;
  final bool gb;

  String get _prefix {
    if (exp) return 'hud_exp';
    return hpBarSpriteFor(fraction);
  }

  void _draw(Canvas canvas, String sprite, Rect dst) {
    final s = FxAtlas.maybe(sprite);
    final img = s == null ? null : FxAtlas.decodedImage(s.image, gb: gb);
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
    // Em barras muito estreitas desenha só o trilho de fundo.
    if (size.width <= cap * 2) {
      final p = Paint()..color = track;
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
      old.fraction != fraction ||
      old.exp != exp ||
      old.height != height ||
      old.track != track ||
      old.gb != gb;
}

/// Ícone de status (`hud_status_*`).
class HudStatusIcon extends StatelessWidget {
  const HudStatusIcon(this.status, {super.key, this.size = 8});

  final Status status;
  final double size;

  // Relaciona cada status ao nome do sprite correspondente.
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
    // Escolhe o sprite do cursor aberto ou fechado.
    final name = open ? 'hud_cursor_right_open' : 'hud_cursor_right';
    if (FxAtlas.maybe(name) == null) {
      return PixelCursor(size: size);
    }
    return FxSpriteView(name: name, width: size, height: size);
  }
}
