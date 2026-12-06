/// Timeline de animação dirigida por frames.
///
/// Uma [FxAction] tem uma duração em frames e recebe `tick(frame)` a cada
/// passo do [FrameClock]. Ações são compostas com [sequence], [parallel],
/// [wait], [call] e [repeat]. [Timeline.play] devolve um `Future` concluído
/// no último frame (ou imediatamente em [FrameClock.skip]).
library;

import 'dart:async';
import 'dart:ui';

import 'frame_clock.dart';

/// Easing aplicado ao progresso normalizado (0..1).
typedef FxEase = double Function(double t);

class FxEasing {
  FxEasing._();

  static double linear(double t) => t;

  /// Easing "degrau" — padrão mais próximo do hardware Game Boy.
  static FxEase stepped(int steps) {
    final n = steps <= 0 ? 1 : steps;
    return (t) => (t * n).floor() / n;
  }

  static double easeIn(double t) => t * t;
  static double easeOut(double t) => 1 - (1 - t) * (1 - t);
  static double easeInOut(double t) =>
      t < 0.5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t);

  /// Mantém o valor até o último frame (animação discreta).
  static double stepEnd(double t) => t >= 1 ? 1 : 0;
}

/// Unidade básica de animação.
abstract class FxAction {
  /// Duração total em frames (pode ser 0 para chamadas instantâneas).
  int get frames;

  /// Executado uma vez antes do primeiro frame.
  void start();

  /// Chamado a cada frame com `1..frames`.
  void tick(int frame);

  /// Executado uma vez no fim (ou no skip).
  void end();

  /// Executado quando a timeline é cancelada (sem aplicar o fim).
  void cancel() {}

  /// Conclui a ação imediatamente, aplicando o estado final.
  void skip() {
    tick(frames);
    end();
  }
}

/// Token de cancelamento compartilhável entre timelines.
class CancelToken {
  bool _cancelled = false;
  final List<void Function()> _callbacks = [];

  bool get isCancelled => _cancelled;

  void cancel() {
    if (_cancelled) return;
    _cancelled = true;
    final callbacks = List<void Function()>.of(_callbacks);
    _callbacks.clear();
    for (final cb in callbacks) {
      cb();
    }
  }

  void _register(void Function() cb) {
    if (_cancelled) {
      cb();
    } else {
      _callbacks.add(cb);
    }
  }

  void _unregister(void Function() cb) => _callbacks.remove(cb);
}

// --------------------------------------------------------------------------
// Ações concretas
// --------------------------------------------------------------------------

class FxKey<T> {
  final int frame;
  final T value;
  const FxKey(this.frame, this.value);
}

class FxTween<T> extends FxAction {
  FxTween({
    required int frames,
    required T from,
    required T to,
    required T Function(T a, T b, double t) lerp,
    required void Function(T value) onUpdate,
    FxEase? easing,
  })  : _frames = frames,
        _from = from,
        _to = to,
        _lerp = lerp,
        _onUpdate = onUpdate,
        _ease = easing ?? FxEasing.linear;

  final int _frames;
  final T _from;
  final T _to;
  final T Function(T a, T b, double t) _lerp;
  final void Function(T value) _onUpdate;
  final FxEase _ease;

  @override
  int get frames => _frames;

  @override
  void start() => _onUpdate(_from);

  @override
  void tick(int frame) {
    final t = _frames <= 0 ? 1.0 : (frame / _frames).clamp(0.0, 1.0);
    _onUpdate(_lerp(_from, _to, _ease(t)));
  }

  @override
  void end() {}
}

class FxTrack<T> extends FxAction {
  FxTrack({
    required int frames,
    required List<FxKey<T>> keys,
    required this.lerp,
    required this.onUpdate,
    this.easing = FxEasing.linear,
  })  : _frames = frames,
        _keys = List<FxKey<T>>.of(keys)
          ..sort((a, b) => a.frame.compareTo(b.frame));

  final int _frames;
  final List<FxKey<T>> _keys;
  final T Function(T a, T b, double t) lerp;
  final void Function(T value) onUpdate;
  final FxEase easing;

  @override
  int get frames => _frames;

  T _valueAt(double t) {
    if (_keys.isEmpty) {
      throw StateError('FxTrack sem keyframes');
    }
    final frame = (_frames <= 0 ? 1.0 : t.clamp(0.0, 1.0)) * _frames;
    if (frame <= _keys.first.frame) return _keys.first.value;
    if (frame >= _keys.last.frame) return _keys.last.value;
    for (var i = 1; i < _keys.length; i++) {
      final a = _keys[i - 1];
      final b = _keys[i];
      if (frame <= b.frame) {
        final span = b.frame - a.frame;
        final local = span <= 0 ? 1.0 : (frame - a.frame) / span;
        return lerp(a.value, b.value, local);
      }
    }
    return _keys.last.value;
  }

  @override
  void start() => onUpdate(_valueAt(0));

  @override
  void tick(int frame) {
    final t = _frames <= 0 ? 1.0 : (frame / _frames).clamp(0.0, 1.0);
    onUpdate(_valueAt(easing(t)));
  }

  @override
  void end() {}
}

class _WaitAction extends FxAction {
  _WaitAction(this.frames);
  @override
  final int frames;
  @override
  void start() {}
  @override
  void tick(int frame) {}
  @override
  void end() {}
}

class _CallAction extends FxAction {
  _CallAction(this.fn);
  final void Function() fn;
  bool _called = false;

  @override
  int get frames => 0;

  @override
  void start() {
    if (_called) return;
    _called = true;
    fn();
  }

  @override
  void tick(int frame) {}
  @override
  void end() {}
}

class _SequenceAction extends FxAction {
  _SequenceAction(this.children);

  final List<FxAction> children;
  @override
  late final int frames = children.fold(0, (sum, c) => sum + c.frames);
  late List<int> _starts;
  int _active = 0;
  bool _startedActive = false;
  bool _began = false;

  @override
  void start() {
    _began = true;
    _starts = [];
    var acc = 0;
    for (final c in children) {
      _starts.add(acc);
      acc += c.frames;
    }
    _active = 0;
    _startedActive = false;
    _syncTo(0);
  }

  void _syncTo(int elapsed) {
    while (_active < children.length) {
      final c = children[_active];
      final start = _starts[_active];
      if (elapsed < start) return;
      if (!_startedActive) {
        c.start();
        _startedActive = true;
      }
      final local = elapsed - start;
      if (local >= c.frames) {
        c.tick(c.frames);
        c.end();
        _active++;
        _startedActive = false;
      } else {
        c.tick(local);
        return;
      }
    }
  }

  @override
  void tick(int frame) => _syncTo(frame);

  @override
  void end() {
    if (!_began) start();
    while (_active < children.length) {
      final c = children[_active];
      if (!_startedActive) {
        c.start();
        _startedActive = true;
      }
      c.tick(c.frames);
      c.end();
      _active++;
      _startedActive = false;
    }
  }

  @override
  void cancel() {
    for (final c in children) {
      c.cancel();
    }
  }
}

class _ParallelAction extends FxAction {
  _ParallelAction(this.children);

  final List<FxAction> children;
  @override
  late final int frames = children.fold(
      0, (maxFrames, c) => c.frames > maxFrames ? c.frames : maxFrames);
  late List<bool> _started;
  late List<bool> _ended;

  @override
  void start() {
    _started = List<bool>.filled(children.length, false);
    _ended = List<bool>.filled(children.length, false);
    for (var i = 0; i < children.length; i++) {
      final c = children[i];
      c.start();
      _started[i] = true;
      if (c.frames <= 0) {
        c.end();
        _ended[i] = true;
      }
    }
  }

  @override
  void tick(int frame) {
    for (var i = 0; i < children.length; i++) {
      if (_ended[i]) continue;
      final c = children[i];
      if (!_started[i]) {
        c.start();
        _started[i] = true;
      }
      c.tick(frame > c.frames ? c.frames : frame);
      if (frame >= c.frames) {
        c.end();
        _ended[i] = true;
      }
    }
  }

  @override
  void end() {
    if (_started.isEmpty) start();
    for (var i = 0; i < children.length; i++) {
      if (_ended[i]) continue;
      final c = children[i];
      if (!_started[i]) {
        c.start();
        _started[i] = true;
      }
      c.tick(c.frames);
      c.end();
      _ended[i] = true;
    }
  }

  @override
  void cancel() {
    for (final c in children) {
      c.cancel();
    }
  }
}

// --------------------------------------------------------------------------
// Combinadores
// --------------------------------------------------------------------------

FxAction sequence(List<FxAction> actions) =>
    actions.length == 1 ? actions.first : _SequenceAction(actions);

FxAction parallel(List<FxAction> actions) =>
    actions.length == 1 ? actions.first : _ParallelAction(actions);

FxAction wait(int frames) => _WaitAction(frames < 0 ? 0 : frames);

FxAction call(void Function() fn) => _CallAction(fn);

FxAction repeat(int times, FxAction Function() build) {
  final actions = <FxAction>[];
  for (var i = 0; i < times; i++) {
    actions.add(build());
  }
  return _SequenceAction(actions);
}

// --------------------------------------------------------------------------
// Helpers tipados (double / Offset / Color / int)
// --------------------------------------------------------------------------

class FxTracks {
  FxTracks._();

  static FxTrack<double> d(
    int frames, {
    required double from,
    required double to,
    required void Function(double value) onUpdate,
    FxEase? easing,
  }) =>
      FxTrack<double>(
        frames: frames,
        keys: [FxKey(0, from), FxKey(frames, to)],
        lerp: (a, b, t) => a + (b - a) * t,
        onUpdate: onUpdate,
        easing: easing ?? FxEasing.linear,
      );

  static FxTrack<Offset> offset(
    int frames, {
    required Offset from,
    required Offset to,
    required void Function(Offset value) onUpdate,
    FxEase? easing,
  }) =>
      FxTrack<Offset>(
        frames: frames,
        keys: [FxKey(0, from), FxKey(frames, to)],
        lerp: (a, b, t) => Offset(
          a.dx + (b.dx - a.dx) * t,
          a.dy + (b.dy - a.dy) * t,
        ),
        onUpdate: onUpdate,
        easing: easing ?? FxEasing.linear,
      );

  static FxTrack<Color> color(
    int frames, {
    required Color from,
    required Color to,
    required void Function(Color value) onUpdate,
    FxEase? easing,
  }) =>
      FxTrack<Color>(
        frames: frames,
        keys: [FxKey(0, from), FxKey(frames, to)],
        lerp: (a, b, t) => Color.lerp(a, b, t) ?? b,
        onUpdate: onUpdate,
        easing: easing ?? FxEasing.linear,
      );

  static FxTrack<int> integer(
    int frames, {
    required int from,
    required int to,
    required void Function(int value) onUpdate,
    FxEase? easing,
  }) =>
      FxTrack<int>(
        frames: frames,
        keys: [FxKey(0, from), FxKey(frames, to)],
        lerp: (a, b, t) => (a + (b - a) * t).round(),
        onUpdate: onUpdate,
        easing: easing ?? FxEasing.linear,
      );
}

// --------------------------------------------------------------------------
// Timeline
// --------------------------------------------------------------------------

class Timeline {
  Timeline(this.clock, {this.cancelToken});

  final FrameClock clock;
  final CancelToken? cancelToken;
  final List<FxAction> _steps = [];

  Timeline add(FxAction action) {
    _steps.add(action);
    return this;
  }

  Timeline addAll(Iterable<FxAction> actions) {
    _steps.addAll(actions);
    return this;
  }

  int get totalFrames => _steps.fold(0, (sum, a) => sum + a.frames);

  Future<void> play() {
    if (_steps.isEmpty) return Future<void>.value();
    final action = _steps.length == 1 ? _steps.first : _SequenceAction(_steps);
    return _TimelineRunner(clock, action, cancelToken).future;
  }
}

class _TimelineRunner implements FrameClockListener {
  _TimelineRunner(this.clock, this.action, CancelToken? token) {
    if (token != null) {
      if (token.isCancelled) {
        _done = true;
        _completer.complete();
        return;
      }
      _cancelCallback = _cancelFromToken;
      token._register(_cancelCallback!);
      _token = token;
    }
    if (clock.isDisposed) {
      _done = true;
      _completer.complete();
      return;
    }
    clock.addListener(this);
    action.start();
    if (action.frames <= 0) {
      action.end();
      _complete();
    }
  }

  final FrameClock clock;
  final FxAction action;
  final Completer<void> _completer = Completer<void>();
  CancelToken? _token;
  void Function()? _cancelCallback;
  int _localFrame = 0;
  bool _done = false;

  Future<void> get future => _completer.future;

  @override
  void onClockFrame(int frame) {
    if (_done) return;
    _localFrame++;
    if (_localFrame >= action.frames) {
      action.tick(action.frames);
      action.end();
      _complete();
      return;
    }
    action.tick(_localFrame);
  }

  @override
  void onClockSkip() {
    if (_done) return;
    action.skip();
    _complete();
  }

  @override
  void onClockCancel() {
    if (_done) return;
    action.cancel();
    _complete();
  }

  void _cancelFromToken() {
    if (_done) return;
    action.cancel();
    _complete();
  }

  void _complete() {
    if (_done) {
      return;
    }
    _done = true;
    clock.removeListener(this);
    if (_cancelCallback != null) {
      _token?._unregister(_cancelCallback!);
    }
    if (!_completer.isCompleted) _completer.complete();
  }
}
