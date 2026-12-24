/// Relógio de animação com passo fixo a 60 Hz.
///
/// O mundo/Flutter entrega `dt` variável (e às vezes com picos). Este relógio
/// acumula o tempo e avança em passos inteiros de 1/60 s, garantindo que
/// timelines tenham a mesma duração em frames em qualquer aparelho.
///
/// Recursos:
/// * [speed] global (0.5x, 1x, 2x, 4x …);
/// * [skip] executa imediatamente o que resta das timelines ativas;
/// * [advance] para testes, avança N frames sem depender de Ticker.
library;

import 'timings.dart';

/// Quem escuta os frames do relógio. Implementado por timelines.
abstract class FrameClockListener {
  /// Chamado uma vez por frame, com o frame local já incrementado.
  void onClockFrame(int frame);

  /// Chamado por [FrameClock.skip] para concluir a animação imediatamente.
  void onClockSkip();

  /// Chamado por [FrameClock.cancelAll] ou descarte.
  void onClockCancel();
}

// Acumula tempo real e produz passos fixos de 60 Hz.
class FrameClock {
  FrameClock({double speed = 1, this.maxStepsPerTick = 5}) : _speed = speed;

  /// Velocidade global da animação (1 = tempo real).
  double _speed;
  double get speed => _speed;
  set speed(double value) {
    if (value <= 0) return;
    _speed = value;
  }

  /// Limite de passos fixos por tick para evitar "espiral da morte" em jank.
  final int maxStepsPerTick;

  final List<FrameClockListener> _listeners = [];
  double _accumulator = 0;
  int _frame = 0;
  bool _disposed = false;

  /// Total de frames desde a criação (útil para animações ambiente).
  int get frame => _frame;

  /// `true` enquanto houver timeline ativa.
  bool get busy => _listeners.isNotEmpty;

  /// `true` depois de [dispose].
  bool get isDisposed => _disposed;

  /// Avança o relógio com um delta variável em segundos.
  void tick(double dtSeconds) {
    if (_disposed || dtSeconds <= 0) return;
    _accumulator += dtSeconds * _speed;
    var steps = 0;
    while (_accumulator >= FxTimings.frameSeconds && steps < maxStepsPerTick) {
      _accumulator -= FxTimings.frameSeconds;
      _advanceOne();
      steps++;
    }
    // Evita acumular dívida infinita depois de um freeze longo.
    if (steps == maxStepsPerTick) _accumulator = 0;
  }

  /// Versão manual (testes): avança exatamente [frames] frames.
  void advance(int frames) {
    if (_disposed) return;
    for (var i = 0; i < frames; i++) {
      _advanceOne();
    }
  }

  // Incrementa o frame e avisa todos os listeners com segurança.
  void _advanceOne() {
    if (_disposed) return;
    _frame++;
    // Cópia defensiva: um listener pode remover a si mesmo durante o frame.
    for (final l in List<FrameClockListener>.of(_listeners)) {
      l.onClockFrame(_frame);
    }
  }

  /// Conclui imediatamente todas as timelines ativas (pular animações).
  void skip() {
    if (_disposed) return;
    for (final l in List<FrameClockListener>.of(_listeners)) {
      l.onClockSkip();
    }
  }

  // Evita registrar o mesmo listener duas vezes.
  void addListener(FrameClockListener listener) {
    if (_disposed) return;
    if (!_listeners.contains(listener)) _listeners.add(listener);
  }

  void removeListener(FrameClockListener listener) {
    _listeners.remove(listener);
  }

  /// Cancela tudo (dispose seguro de overlays/telas).
  void cancelAll() {
    for (final l in List<FrameClockListener>.of(_listeners)) {
      l.onClockCancel();
    }
    _listeners.clear();
  }

  // Marca como descartado e cancela todas as timelines ativas.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    cancelAll();
  }
}
