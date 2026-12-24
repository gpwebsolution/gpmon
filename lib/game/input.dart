/// Roteador de entrada unificado (teclado + botões na tela).
library;

import 'dart:async';

import 'maps.dart';

// Botões virtuais usados pelo jogo.
enum Btn { up, down, left, right, a, b, start, select }

// Ajuda a identificar direções dentre os botões.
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

// Encaminha teclas e toques para a tela ativa.
class InputRouter {
  final List<Btn> _heldDirs = [];
  final Set<Btn> _heldButtons = {};
  final List<void Function(Btn)> _handlers = [];
  final Map<Btn, Timer> _repeatTimers = {};
  Timer? _emergencyTimer;

  /// Chamado quando START+B ficam segurados por 2 s (destrava overlays).
  void Function()? onEmergencyUnlock;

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
    _heldButtons.clear();
    _emergencyTimer?.cancel();
    _emergencyTimer = null;
    for (final t in _repeatTimers.values) {
      t.cancel();
    }
    _repeatTimers.clear();
  }

  /// Solta todas as direções sem mexer na pilha de handlers (ciclo de vida).
  void clearHeld() => _clearHeld();

  bool get uiActive => _handlers.isNotEmpty;

  // Processa aperto de botão e aplica repetição nas direções.
  void down(Btn b, {bool repeat = false}) {
    if (b.isDir) {
      if (!_heldDirs.contains(b)) _heldDirs.add(b);
      if (!repeat) _startRepeat(b);
    } else if (!repeat) {
      _heldButtons.add(b);
      _checkEmergency();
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
    _heldButtons.remove(b);
    _repeatTimers.remove(b)?.cancel();
    if (_emergencyTimer != null &&
        !(_heldButtons.contains(Btn.start) && _heldButtons.contains(Btn.b))) {
      _emergencyTimer?.cancel();
      _emergencyTimer = null;
    }
  }

  void _checkEmergency() {
    if (_emergencyTimer != null) return;
    if (!(_heldButtons.contains(Btn.start) && _heldButtons.contains(Btn.b))) {
      return;
    }
    _emergencyTimer = Timer(const Duration(seconds: 2), () {
      _emergencyTimer = null;
      if (_heldButtons.contains(Btn.start) && _heldButtons.contains(Btn.b)) {
        onEmergencyUnlock?.call();
      }
    });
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
