/// Mapeamento de teclas físicas para os botões do jogo.
///
/// O save guarda apenas overrides em `options['keyBindings']`. Sem overrides,
/// cada botão usa a lista padrão (setas/WASD para direções, Z/Enter/Espaço
/// para A etc.).
library;

import 'package:flutter/services.dart' show LogicalKeyboardKey;

import 'input.dart';

// Guarda quais teclas acionam cada botão do jogo.
class KeyBindings {
  KeyBindings._(this._keys, this._overrides);

  // Mapeamento padrão usando setas, WASD, Z e X.
  static final Map<Btn, List<LogicalKeyboardKey>> defaults = {
    Btn.up: [
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.keyW,
    ],
    Btn.down: [
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.keyS,
    ],
    Btn.left: [
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.keyA,
    ],
    Btn.right: [
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.keyD,
    ],
    Btn.a: [
      LogicalKeyboardKey.keyZ,
      LogicalKeyboardKey.enter,
      LogicalKeyboardKey.numpadEnter,
      LogicalKeyboardKey.space,
    ],
    Btn.b: [
      LogicalKeyboardKey.keyX,
      LogicalKeyboardKey.escape,
      LogicalKeyboardKey.backspace,
    ],
    Btn.start: [LogicalKeyboardKey.keyP],
    Btn.select: [
      LogicalKeyboardKey.shiftLeft,
      LogicalKeyboardKey.shiftRight,
    ],
  };

  final Map<Btn, Set<int>> _keys;
  final Map<Btn, int> _overrides;

  // Carrega atalhos salvos, usando os padrões quando faltam.
  factory KeyBindings.fromOptions(Map<String, dynamic> options) {
    final keys = <Btn, Set<int>>{
      for (final e in defaults.entries)
        e.key: {for (final key in e.value) key.keyId},
    };
    final overrides = <Btn, int>{};
    final raw = options['keyBindings'];
    if (raw is Map) {
      for (final btn in Btn.values) {
        final value = raw[btn.name];
        if (value is num) {
          final id = value.toInt();
          keys[btn] = {id};
          overrides[btn] = id;
        }
      }
    }
    return KeyBindings._(keys, overrides);
  }

  // Descobre qual botão corresponde a uma tecla apertada.
  Btn? buttonFor(LogicalKeyboardKey key) {
    for (final btn in Btn.values) {
      if (_keys[btn]?.contains(key.keyId) ?? false) return btn;
    }
    return null;
  }

  void bind(Btn btn, LogicalKeyboardKey key) {
    _keys[btn] = {key.keyId};
    _overrides[btn] = key.keyId;
  }

  void reset() {
    _keys
      ..clear()
      ..addAll({
        for (final e in defaults.entries)
          e.key: {for (final key in e.value) key.keyId},
      });
    _overrides.clear();
  }

  Map<String, dynamic> toJson() => {
        for (final e in _overrides.entries) e.key.name: e.value,
      };

  String labelFor(Btn btn) {
    final ids = _keys[btn];
    if (ids == null || ids.isEmpty) return '?';
    return labelForId(ids.first);
  }

  static final Map<int, String> _aliases = {
    LogicalKeyboardKey.escape.keyId: 'ESC',
    LogicalKeyboardKey.space.keyId: 'ESPAÇO',
    LogicalKeyboardKey.enter.keyId: 'ENTER',
    LogicalKeyboardKey.numpadEnter.keyId: 'ENTER',
    LogicalKeyboardKey.backspace.keyId: 'BACK',
    LogicalKeyboardKey.tab.keyId: 'TAB',
    LogicalKeyboardKey.shiftLeft.keyId: 'SHIFT',
    LogicalKeyboardKey.shiftRight.keyId: 'SHIFT',
    LogicalKeyboardKey.controlLeft.keyId: 'CTRL',
    LogicalKeyboardKey.controlRight.keyId: 'CTRL',
    LogicalKeyboardKey.altLeft.keyId: 'ALT',
    LogicalKeyboardKey.altRight.keyId: 'ALT',
    LogicalKeyboardKey.metaLeft.keyId: 'META',
    LogicalKeyboardKey.metaRight.keyId: 'META',
    LogicalKeyboardKey.arrowUp.keyId: 'CIMA',
    LogicalKeyboardKey.arrowDown.keyId: 'BAIXO',
    LogicalKeyboardKey.arrowLeft.keyId: 'ESQ',
    LogicalKeyboardKey.arrowRight.keyId: 'DIR',
  };

  static String labelForId(int id) {
    final alias = _aliases[id];
    if (alias != null) return alias;
    final key = LogicalKeyboardKey.findKeyByKeyId(id);
    if (key == null) return '?';
    final label = key.keyLabel;
    if (label.isNotEmpty && label.length <= 5) return label.toUpperCase();
    return (key.debugName ?? '?').replaceAll(' ', '').toUpperCase();
  }
}
