/// Camada de efeitos em 160x144 por cima da cena.
///
/// O [FxLayer] é dono de um [Ticker] que alimenta o [FrameClock]. Ele desenha
/// efeitos de tela (flash, fade, máscara, scanline, partículas) e aplica
/// filtros de paleta (inverter, escurecer, tonalizar) sem recriar a cena.
library;

import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../game/options.dart';
import 'frame_clock.dart';
import 'palette.dart';
import 'timings.dart';

// --------------------------------------------------------------------------
// Sprite sheet / atlas
// --------------------------------------------------------------------------

class SpriteSheet {
  SpriteSheet({
    required this.image,
    required this.frameW,
    required this.frameH,
  });

  final ui.Image image;
  final int frameW;
  final int frameH;

  int get columns => image.width ~/ frameW;
  int get rows => image.height ~/ frameH;
  int get frameCount => columns * rows;

  late final List<Rect> _srcRects = List<Rect>.generate(
    frameCount,
    (i) => Rect.fromLTWH(
      ((i % columns) * frameW).toDouble(),
      ((i ~/ columns) * frameH).toDouble(),
      frameW.toDouble(),
      frameH.toDouble(),
    ),
    growable: false,
  );

  static Future<SpriteSheet> load(
    String asset, {
    required int frameW,
    required int frameH,
  }) async {
    final data = await rootBundle.load(asset);
    final codec = await ui.instantiateImageCodec(
      Uint8List.sublistView(data),
    );
    final frame = await codec.getNextFrame();
    return SpriteSheet(image: frame.image, frameW: frameW, frameH: frameH);
  }

  void drawFrame(Canvas canvas, int index, Rect dst, Paint paint) {
    if (frameCount <= 0) return;
    canvas.drawImageRect(image, _srcRects[index % frameCount], dst, paint);
  }
}

// --------------------------------------------------------------------------
// Partículas
// --------------------------------------------------------------------------

enum ParticlePath { line, arc, zigzag, spiral, fall, rise, radial, stationary }

class _ParticleSeed {
  const _ParticleSeed({
    required this.jitter,
    required this.startOffset,
    required this.speed,
  });

  final double jitter;
  final double startOffset;
  final double speed;
}

class ParticleEmitter {
  ParticleEmitter({
    required this.sheet,
    required this.from,
    required this.to,
    this.count = 8,
    this.lifeFrames = 18,
    this.path = ParticlePath.line,
    this.seed = 1,
    this.spread = 6,
    this.scale = 1,
    this.flip = false,
    this.fadeOut = true,
  });

  final SpriteSheet sheet;
  final Offset from;
  final Offset to;
  final int count;
  final int lifeFrames;
  final ParticlePath path;
  final int seed;
  final double spread;
  final double scale;
  final bool flip;
  final bool fadeOut;

  late final List<_ParticleSeed> _seeds = List<_ParticleSeed>.generate(
    count,
    (i) {
      final r = Random(seed * 7919 + i * 104729);
      return _ParticleSeed(
        jitter: (r.nextDouble() * 2 - 1) * spread,
        startOffset: r.nextDouble() * 0.30,
        speed: 0.75 + r.nextDouble() * 0.5,
      );
    },
    growable: false,
  );

  void paint(Canvas canvas, int localFrame, Paint paint) {
    if (sheet.frameCount <= 0) return;
    final life = lifeFrames <= 0 ? 1 : lifeFrames;
    for (var i = 0; i < _seeds.length; i++) {
      final s = _seeds[i];
      final t = ((localFrame / life) * s.speed + s.startOffset).clamp(0.0, 1.0);
      final base = Offset.lerp(from, to, t)!;
      final pos = _position(i, base, t, s.jitter);
      final alpha = fadeOut ? (1.0 - t) : 1.0;
      paint.color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0));
      final frame = (t * (sheet.frameCount - 1)).floor();
      final w = sheet.frameW * scale;
      final h = sheet.frameH * scale;
      final dst = Rect.fromCenter(center: pos, width: w, height: h);
      if (flip) {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.scale(-1, 1);
        canvas.translate(-pos.dx, -pos.dy);
        sheet.drawFrame(canvas, frame, dst, paint);
        canvas.restore();
      } else {
        sheet.drawFrame(canvas, frame, dst, paint);
      }
    }
  }

  Offset _position(int i, Offset base, double t, double jitter) {
    switch (path) {
      case ParticlePath.line:
        return base + Offset(jitter * (1 - t), 0);
      case ParticlePath.arc:
        return base + Offset(jitter * (1 - t), -sin(pi * t) * spread * 1.8);
      case ParticlePath.zigzag:
        return base + Offset(sin(t * pi * 6) * spread, jitter * (1 - t));
      case ParticlePath.spiral:
        final angle = t * pi * 4;
        final radius = spread * (1 - t);
        return base + Offset(cos(angle) * radius, sin(angle) * radius);
      case ParticlePath.fall:
        return from + Offset(jitter, t * spread * 4);
      case ParticlePath.rise:
        return from + Offset(jitter, -t * spread * 4);
      case ParticlePath.radial:
        final angle = (i / max(1, count)) * 2 * pi;
        return from + Offset(cos(angle), sin(angle)) * (t * spread * 4);
      case ParticlePath.stationary:
        return from + Offset(jitter, jitter * 0.5);
    }
  }
}

// --------------------------------------------------------------------------
// Efeitos
// --------------------------------------------------------------------------

enum ShakePattern { linear, alternating, decaying }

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

  void paint(Canvas canvas, Size size, int frame) {}
}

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
  void paint(Canvas canvas, Size size, int frame) {
    final cap = FxLayerController.reduceFlashes ? reducedFlashCap : maxAlpha;
    final a = (min(maxAlpha, cap) * (1 - progress(frame))).clamp(0.0, 1.0);
    if (a <= 0) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = color.withValues(alpha: a),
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
  void paint(Canvas canvas, Size size, int frame) {
    final p = progress(frame);
    final a = (from + (to - from) * p).clamp(0.0, 1.0);
    if (a <= 0) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = color.withValues(alpha: a),
    );
  }
}

class _MaskEffect extends FxEffect {
  _MaskEffect({
    required super.startFrame,
    required super.frames,
    required this.rect,
    required this.color,
  });

  final Rect rect;
  final Color color;

  @override
  void paint(Canvas canvas, Size size, int frame) {
    final paint = Paint()..color = color;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, rect.top), paint);
    canvas.drawRect(
      Rect.fromLTWH(0, rect.bottom, size.width, size.height - rect.bottom),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(0, rect.top, rect.left, rect.height),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(rect.right, rect.top, size.width - rect.right, rect.height),
      paint,
    );
  }
}

class _ScanlineEffect extends FxEffect {
  _ScanlineEffect({
    required super.startFrame,
    required super.frames,
    this.amplitude = 1,
  });

  final double amplitude;

  @override
  void paint(Canvas canvas, Size size, int frame) {
    final paint = Paint()..color = const Color(0x22000000);
    final p = progress(frame);
    final strength = sin(pi * p) * amplitude;
    for (var y = 0; y < size.height; y += 2) {
      final shift = sin((y + frame) * 0.5) * strength;
      canvas.drawRect(
        Rect.fromLTWH(shift, y.toDouble(), size.width, 1),
        paint,
      );
    }
  }
}

class _ParticlesEffect extends FxEffect {
  _ParticlesEffect({required super.startFrame, required this.emitter})
      : super(frames: emitter.lifeFrames);

  final ParticleEmitter emitter;

  @override
  void paint(Canvas canvas, Size size, int frame) {
    final paint = Paint()
      ..isAntiAlias = false
      ..filterQuality = FilterQuality.none;
    emitter.paint(canvas, frame - startFrame, paint);
  }
}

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

class _FilterCycleEffect extends FxEffect {
  _FilterCycleEffect({
    required super.startFrame,
    required super.frames,
    required this.filters,
    required this.framesPerStep,
  });

  final List<ColorFilter> filters;
  final int framesPerStep;

  ColorFilter? filterAt(int frame) {
    if (filters.isEmpty) return null;
    final step = max(1, framesPerStep);
    final elapsed = (frame - startFrame).clamp(0, frames);
    return filters[(elapsed ~/ step) % filters.length];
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
  bool get hasEffects => _effects.isNotEmpty;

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

  void mask(Rect rect,
          {int frames = 20, Color color = const Color(0xFF000000)}) =>
      _add(_MaskEffect(
        startFrame: _frame,
        frames: frames,
        rect: rect,
        color: color,
      ));

  void scanline({int frames = 30, double amplitude = 1}) => _add(
        _ScanlineEffect(
          startFrame: _frame,
          frames: frames,
          amplitude: amplitude,
        ),
      );

  void emit(ParticleEmitter emitter) => _add(
        _ParticlesEffect(startFrame: _frame, emitter: emitter),
      );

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

  /// Alterna entre filtros de paleta (ex.: clarão → escuro → clarão).
  void paletteCycle(
    List<ColorFilter> filters, {
    int framePerStep = FxTimings.paletteFlash,
    int cycles = 1,
  }) {
    if (filters.isEmpty || cycles <= 0) return;
    _add(_FilterCycleEffect(
      startFrame: _frame,
      frames: framePerStep * filters.length * cycles,
      filters: filters,
      framesPerStep: framePerStep,
    ));
  }

  /// Escurece em [step] degraus de uma paleta de 4 tons (0..4).
  void dim(int step, {int frames = 30, bool hold = true}) {
    final level = step.clamp(0, 4);
    _add(_FadeEffect(
      startFrame: _frame,
      frames: frames,
      color: GbTones.darkest,
      from: 0,
      to: level / 4,
      hold: hold,
    ));
  }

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

  /// Filtros de paleta ativos, do mais externo para o mais interno.
  List<ColorFilter> get activeFilters {
    final filters = <ColorFilter>[];
    for (final e in _effects) {
      if (!e.isActive(_frame)) continue;
      if (e is _InvertEffect) {
        if (!FxLayerController.reduceFlashes) {
          filters.add(PaletteService.invert());
        }
      } else if (e is _DarkenEffect) {
        filters.add(PaletteService.darken(e.steps));
      } else if (e is _TintEffect) {
        filters.add(PaletteService.tint(e.color, e.amount));
      } else if (e is _FilterCycleEffect) {
        final f = e.filterAt(_frame);
        if (f != null) filters.add(f);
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
        for (final filter in widget.controller.activeFilters) {
          scene = ColorFiltered(colorFilter: filter, child: scene);
        }
        return Stack(
          fit: StackFit.expand,
          children: [
            scene,
            RepaintBoundary(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _FxPainter(widget.controller),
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
  _FxPainter(this.controller);

  final FxLayerController controller;

  @override
  void paint(Canvas canvas, Size size) {
    for (final effect in controller._effects) {
      if (effect.isActive(controller.frame)) {
        effect.paint(canvas, size, controller.frame);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FxPainter oldDelegate) => true;
}

/// Utilitário de distorção por scanline: desenha [image] em faixas de 1–2 px,
/// deslocando cada faixa horizontalmente (efeito psíquico/nevoeiro).
class ScanlineImage {
  ScanlineImage._();

  static void draw(
    Canvas canvas,
    ui.Image image,
    Rect src,
    Rect dst, {
    required int frame,
    double amplitude = 1,
    double frequency = 0.5,
    int bandHeight = 1,
    Paint? paint,
  }) {
    final p = paint ??
        (Paint()
          ..isAntiAlias = false
          ..filterQuality = FilterQuality.none);
    final h = max(1, bandHeight);
    for (var y = 0; y < src.height; y += h) {
      final rows = min(h, src.height - y);
      final shift = sin((y + frame) * frequency) * amplitude;
      final srcBand =
          Rect.fromLTWH(src.left, src.top + y, src.width, rows.toDouble());
      final dstBand = Rect.fromLTWH(
        dst.left + shift,
        dst.top + y * (dst.height / src.height),
        dst.width,
        rows * (dst.height / src.height),
      );
      canvas.drawImageRect(image, srcBand, dstBand, p);
    }
  }
}
