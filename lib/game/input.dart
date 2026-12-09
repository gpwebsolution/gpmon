/// Roteador de entrada unificado (teclado + botões na tela).
library;

import 'dart:async';

import 'maps.dart';

enum Btn { up, down, left, right, a, b, start, select }

extension BtnX on Btn {
  bool get isDir => index <= Btn.right.index;
  Dir? get dir => switch (this) {
        Btn.up => Dir.up,
        Btn.down => Dir.down,
        Btn.left => Dir.left,
        Btn.right => Dir.right,
        _ => null,
      };
}

class InputRouter {
  final List<Btn> _heldDirs = [];
  final List<void Function(Btn)> _handlers = [];
  final Map<Btn, Timer> _repeatTimers = {};

  /// Chamado no mundo aberto (nenhuma tela de UI ativa) para botões A/B.
  void Function(Btn)? onWorldPress;

  /// Chamado na pressão inicial (nunca na repetição) de A/B/direção.
  void Function(Btn)? onButtonDown;

  /// Sensibilidade do D-Pad para navegação em menus (toque/teclado segurado).
  Duration repeatDelay = const Duration(milliseconds: 350);
  Duration repeatInterval = const Duration(milliseconds: 100);

  void push(void Function(Btn) h) {
    // Ao abrir uma tela nova, nada que estava segurado no mundo deve vazar
    // para ela (nem timers de repetição antigos).
    _clearHeld();
    _handlers.add(h);
  }

  void remove(void Function(Btn) h) {
    _handlers.remove(h);
    // O handler do topo mudou: cancela repetição e solta direções antigas.
    _clearHeld();
  }

  void _clearHeld() {
    _heldDirs.clear();
    for (final t in _repeatTimers.values) {
      t.cancel();
    }
    _repeatTimers.clear();
  }

  /// Solta todas as direções sem mexer na pilha de handlers (ciclo de vida).
  void clearHeld() => _clearHeld();

  bool get uiActive => _handlers.isNotEmpty;

  void down(Btn b, {bool repeat = false}) {
    if (b.isDir) {
      if (!_heldDirs.contains(b)) _heldDirs.add(b);
      if (!repeat) _startRepeat(b);
    }
    if (!repeat && (b.isDir || b == Btn.a || b == Btn.b)) {
      onButtonDown?.call(b);
    }
    if (_handlers.isNotEmpty) {
      _handlers.last(b);
      return;
    }
    if (!repeat && !b.isDir) onWorldPress?.call(b);
  }

  void up(Btn b) {
    _heldDirs.remove(b);
    _repeatTimers.remove(b)?.cancel();
  }

  void _startRepeat(Btn b) {
    _repeatTimers.remove(b)?.cancel();
    if (_handlers.isEmpty) return;
    _repeatTimers[b] = Timer(repeatDelay, () {
      if (!_heldDirs.contains(b) || _handlers.isEmpty) return;
      _handlers.last(b);
      _repeatTimers[b] = Timer.periodic(repeatInterval, (_) {
        if (!_heldDirs.contains(b) || _handlers.isEmpty) {
          _repeatTimers.remove(b)?.cancel();
          return;
        }
        _handlers.last(b);
      });
    });
  }

  void reset() {
    _clearHeld();
    _handlers.clear();
  }

  /// Última direção pressionada ainda mantida.
  Dir? get heldDir => _heldDirs.isEmpty ? null : _heldDirs.last.dir;
}
