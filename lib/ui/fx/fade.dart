/// Fade de tela dirigido por frames (nunca por relógio de parede).
library;

import 'frame_clock.dart';

/// Interpola de 0→1 (fade out) ou 1→0 (fade in) em [totalFrames].
class FadeTimeline implements FrameClockListener {
  FadeTimeline({
    required this.out,
    required this.totalFrames,
    this.onComplete,
  }) : value = out ? 0.0 : 1.0;

  final bool out;
  final int totalFrames;
  final void Function()? onComplete;

  double value;
  int _frame = 0;
  bool _done = false;
  FrameClock? _clock;

  bool get done => _done;

  double get _from => out ? 0.0 : 1.0;
  double get _to => out ? 1.0 : 0.0;

  // Começa a escutar os frames do relógio para avançar o fade.
  void start(FrameClock clock) {
    if (_done) return;
    _clock = clock;
    clock.addListener(this);
  }

  @override
  // Incrementa o progresso e calcula a opacidade interpolada.
  void onClockFrame(int frame) {
    if (_done) return;
    _frame++;
    final total = totalFrames <= 0 ? 1 : totalFrames;
    final t = (_frame / total).clamp(0.0, 1.0);
    value = _from + (_to - _from) * t;
    if (_frame >= total) _finish();
  }

  @override
  void onClockSkip() => _finish();

  @override
  void onClockCancel() => _detach();

  void cancel() => _detach();

  // Garante o valor final, desconecta e chama o callback.
  void _finish() {
    if (_done) return;
    value = _to;
    _detach();
    onComplete?.call();
  }

  // Remove o listener e marca a timeline como concluída.
  void _detach() {
    if (_done) return;
    _done = true;
    _clock?.removeListener(this);
    _clock = null;
  }
}
