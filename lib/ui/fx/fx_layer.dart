/// Camada de efeitos em 160x144 por cima da cena.
///
/// O [FxLayer] é dono de um [Ticker] que alimenta o [FrameClock]. Ele desenha
/// efeitos de tela (flash, fade, tremor, zoom, parallax) e aplica filtros de
/// paleta (inverter, escurecer, tonalizar) sem recriar a cena.
library;

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../game/options.dart';
import 'frame_clock.dart';
import 'palette.dart';
import 'timings.dart';

// --------------------------------------------------------------------------
// Efeitos
// --------------------------------------------------------------------------

// Padrões de tremor usados pelos efeitos de tela.
enum ShakePattern { linear, alternating, decaying }

// Base de todo efeito: janela de frames e progresso.
abstract class FxEffect {
  FxEffect({required this.startFrame, required this.frames, this.hold = false});

  final int startFrame;
  final int frames;
  final bool hold;

  bool expiredAt(int frame) => !hold && frame >= startFrame + frames;

  bool isActive(int frame) =>
      frame >= startFrame && (hold || frame < startFrame + frames);

  double progress(int frame) {
    if (frames <= 0) return 1;
    return ((frame - startFrame) / frames).clamp(0.0, 1.0);
  }

  void paint(Canvas canvas, Size size, int frame, PaletteMode mode) {}
}

// Clarão colorido que some conforme os frames passam.
class _FlashEffect extends FxEffect {
  _FlashEffect({
    required super.startFrame,
    required super.frames,
    required this.color,
    this.maxAlpha = 1,
  });

  final Color color;
  final double maxAlpha;

  @override
  void paint(Canvas canvas, Size size, int frame, PaletteMode mode) {
    final cap = FxLayerController.reduceFlashes ? reducedFlashCap : maxAlpha;
    final a = (min(maxAlpha, cap) * (1 - progress(frame))).clamp(0.0, 1.0);
    if (a <= 0) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = PaletteService.resolveColor(mode, color).withValues(alpha: a),
    );
  }
}

class _FadeEffect extends FxEffect {
  _FadeEffect({
    required super.startFrame,
    required super.frames,
    required this.color,
    required this.from,
    required this.to,
    super.hold,
  });

  final Color color;
  final double from;
  final double to;

  @override
  void paint(Canvas canvas, Size size, int frame, PaletteMode mode) {
    final p = progress(frame);
    final a = (from + (to - from) * p).clamp(0.0, 1.0);
    if (a <= 0) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = PaletteService.resolveColor(mode, color).withValues(alpha: a),
    );
  }
}

// Desloca a tela com diferentes padrões de tremor.
class _ShakeEffect extends FxEffect {
  _ShakeEffect({
    required super.startFrame,
    required super.frames,
    required this.ampX,
    required this.ampY,
    required this.pattern,
  });

  final double ampX;
  final double ampY;
  final ShakePattern pattern;

  Offset offsetAt(int frame) {
    final p = progress(frame);
    final fade = 1 - p;
    switch (pattern) {
      case ShakePattern.linear:
        return Offset((ampX * fade).roundToDouble(), 0);
      case ShakePattern.alternating:
        final step = (frame - startFrame) ~/ 2;
        final sign = step.isEven ? 1.0 : -1.0;
        return Offset((ampX * fade * sign).roundToDouble(),
            (ampY * fade * sign).roundToDouble());
      case ShakePattern.decaying:
        final wave = sin((frame - startFrame) * pi / 2);
        return Offset((ampX * fade * wave).roundToDouble(),
            (ampY * fade * wave).roundToDouble());
    }
  }
}

// Aplica zoom suave em sino durante o efeito.
class _ZoomEffect extends FxEffect {
  _ZoomEffect({
    required super.startFrame,
    required super.frames,
    required this.amount,
  });

  final double amount;

  double scaleAt(int frame) {
    final p = progress(frame);
    return 1 + amount * sin(pi * p);
  }
}

// Move a câmera com desaceleração progressiva.
class _PanEffect extends FxEffect {
  _PanEffect({
    required super.startFrame,
    required super.frames,
    required this.dx,
    required this.dy,
  });

  final double dx;
  final double dy;

  Offset offsetAt(int frame) {
    final p = progress(frame);
    final ease = 1 - pow(1 - p, 2);
    return Offset(dx * ease, dy * ease);
  }
}

class _InvertEffect extends FxEffect {
  _InvertEffect({required super.startFrame, required super.frames});
}

class _DarkenEffect extends FxEffect {
  _DarkenEffect(
      {required super.startFrame, required super.frames, this.steps = 1});
  final int steps;
}

class _TintEffect extends FxEffect {
  _TintEffect({
    required super.startFrame,
    required super.frames,
    required this.color,
    required this.amount,
  });
  final Color color;
  final double amount;
}

// --------------------------------------------------------------------------
// Controlador
// --------------------------------------------------------------------------

class FxLayerController extends ChangeNotifier {
  /// Acessibilidade: limita flashes fortes e remove inversões de tela.
  static bool reduceFlashes = false;

  /// Limita a opacidade de clarões de sprites conforme a acessibilidade.
  static double limitFlash(double alpha) =>
      limitFlashAlpha(alpha, reduceFlashes: reduceFlashes);

  final List<FxEffect> _effects = [];
  int _frame = 0;

  int get frame => _frame;

  void setFrame(int frame) {
    if (frame == _frame) return;
    _frame = frame;
    if (_effects.isEmpty) return;
    final before = _effects.length;
    _effects.removeWhere((e) => e.expiredAt(frame));
    if (before != _effects.length || _effects.isNotEmpty) {
      notifyListeners();
    }
  }

  void _add(FxEffect effect) {
    _effects.add(effect);
    notifyListeners();
  }

  void shake({
    double ampX = 2,
    double ampY = 0,
    int frames = FxTimings.screenShakeShort,
    ShakePattern pattern = ShakePattern.alternating,
  }) =>
      _add(_ShakeEffect(
        startFrame: _frame,
        frames: frames,
        ampX: ampX,
        ampY: ampY,
        pattern: pattern,
      ));

  void zoom({
    double amount = 0.05,
    int frames = FxTimings.cameraZoom,
  }) =>
      _add(_ZoomEffect(
        startFrame: _frame,
        frames: frames,
        amount: amount,
      ));

  void pan({
    double dx = 0,
    double dy = 0,
    int frames = FxTimings.cameraPan,
  }) =>
      _add(_PanEffect(
        startFrame: _frame,
        frames: frames,
        dx: dx,
        dy: dy,
      ));

  void flash({
    Color color = const Color(0xFFFFFFFF),
    int frames = FxTimings.paletteFlash,
    double maxAlpha = 1,
  }) =>
      _add(_FlashEffect(
        startFrame: _frame,
        frames: frames,
        color: color,
        maxAlpha: maxAlpha,
      ));

  void fadeTo(
    Color color, {
    int frames = 30,
    double from = 0,
    double to = 1,
    bool hold = true,
  }) =>
      _add(_FadeEffect(
        startFrame: _frame,
        frames: frames,
        color: color,
        from: from,
        to: to,
        hold: hold,
      ));

  void invert({int frames = FxTimings.paletteFlash}) =>
      _add(_InvertEffect(startFrame: _frame, frames: frames));

  void darken(int steps, {int frames = FxTimings.paletteFlash}) =>
      _add(_DarkenEffect(startFrame: _frame, frames: frames, steps: steps));

  void tint(Color color,
          {int frames = FxTimings.paletteFlash, double amount = 0.5}) =>
      _add(_TintEffect(
        startFrame: _frame,
        frames: frames,
        color: color,
        amount: amount,
      ));

  void clear() {
    if (_effects.isEmpty) return;
    _effects.clear();
    notifyListeners();
  }

  /// Deslocamento inteiro da tela somando todos os tremores ativos.
  Offset get shakeOffset {
    var dx = 0.0;
    var dy = 0.0;
    for (final e in _effects) {
      if (e is _ShakeEffect && e.isActive(_frame)) {
        final o = e.offsetAt(_frame);
        dx += o.dx;
        dy += o.dy;
      }
    }
    return Offset(dx.roundToDouble(), dy.roundToDouble());
  }

  /// Escala de câmera aplicada à cena (1 = sem zoom).
  double get cameraScale {
    var scale = 1.0;
    for (final e in _effects) {
      if (e is _ZoomEffect && e.isActive(_frame)) {
        scale *= e.scaleAt(_frame);
      }
    }
    return scale;
  }

  /// Deslocamento de câmera (parallax), em pixels de tela.
  Offset get cameraOffset {
    var dx = 0.0;
    var dy = 0.0;
    for (final e in _effects) {
      if (e is _PanEffect && e.isActive(_frame)) {
        final o = e.offsetAt(_frame);
        dx += o.dx;
        dy += o.dy;
      }
    }
    return Offset(dx.roundToDouble(), dy.roundToDouble());
  }

  /// Filtros de paleta ativos no modo SGB (compatibilidade/testes).
  List<ColorFilter> get activeFilters => activeFiltersFor(PaletteMode.sgb);

  /// Filtros de paleta ativos, do mais externo para o mais interno.
  List<ColorFilter> activeFiltersFor(PaletteMode mode) {
    final filters = <ColorFilter>[];
    for (final e in _effects) {
      if (!e.isActive(_frame)) continue;
      if (e is _InvertEffect) {
        if (!FxLayerController.reduceFlashes) {
          filters.add(PaletteService.invert(mode: mode));
        }
      } else if (e is _DarkenEffect) {
        filters.add(PaletteService.darken(e.steps, mode: mode));
      } else if (e is _TintEffect) {
        filters.add(PaletteService.tint(e.color, e.amount, mode: mode));
      }
    }
    return filters;
  }

  @override
  void dispose() {
    _effects.clear();
    super.dispose();
  }
}

// --------------------------------------------------------------------------
// Widget
// --------------------------------------------------------------------------

class FxLayer extends StatefulWidget {
  const FxLayer({
    super.key,
    required this.clock,
    required this.controller,
    required this.child,
  });

  final FrameClock clock;
  final FxLayerController controller;
  final Widget child;

  @override
  State<FxLayer> createState() => _FxLayerState();
}

class _FxLayerState extends State<FxLayer> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1000000.0;
    _last = elapsed;
    if (dt <= 0) return;
    widget.clock.tick(dt);
    widget.controller.setFrame(widget.clock.frame);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final mode = PaletteModeScope.of(context);
        Widget scene = RepaintBoundary(child: widget.child);
        final scale = widget.controller.cameraScale;
        if (scale != 1) {
          scene = Transform.scale(
            scale: scale,
            alignment: Alignment.center,
            child: scene,
          );
        }
        final offset =
            widget.controller.shakeOffset + widget.controller.cameraOffset;
        if (offset != Offset.zero) {
          scene = Transform.translate(offset: offset, child: scene);
        }
        for (final filter in widget.controller.activeFiltersFor(mode)) {
          scene = ColorFiltered(colorFilter: filter, child: scene);
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            scene,
            RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _FxPainter(widget.controller, mode),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FxPainter extends CustomPainter {
  _FxPainter(this.controller, this.mode);

  final FxLayerController controller;
  final PaletteMode mode;

  @override
  void paint(Canvas canvas, Size size) {
    for (final effect in controller._effects) {
      if (effect.isActive(controller.frame)) {
        effect.paint(canvas, size, controller.frame, mode);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FxPainter oldDelegate) => true;
}
