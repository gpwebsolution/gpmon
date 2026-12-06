/// Roteador de entrada unificado (teclado + botões na tela).
library;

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

  /// Chamado no mundo aberto (nenhuma tela de UI ativa) para botões A/B.
  void Function(Btn)? onWorldPress;

  void push(void Function(Btn) h) => _handlers.add(h);
  void remove(void Function(Btn) h) => _handlers.remove(h);
  bool get uiActive => _handlers.isNotEmpty;

  void down(Btn b, {bool repeat = false}) {
    if (b.isDir && !_heldDirs.contains(b)) _heldDirs.add(b);
    if (_handlers.isNotEmpty) {
      _handlers.last(b);
      return;
    }
    if (!repeat && !b.isDir) onWorldPress?.call(b);
  }

  void up(Btn b) => _heldDirs.remove(b);

  void reset() {
    _heldDirs.clear();
    _handlers.clear();
  }

  /// Última direção pressionada ainda mantida.
  Dir? get heldDir => _heldDirs.isEmpty ? null : _heldDirs.last.dir;
}
