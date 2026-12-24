/// Paleta e filtros de cor no estilo Game Boy.
///
/// O jogo é desenhado em cores (SUPER GAME BOY) mas pode ser convertido para a paleta
/// verde de 4 tons do Game Boy clássico. Cores comuns são resolvidas para um
/// dos quatro tons exatos de [GbTones]; os efeitos de batalha (inverter,
/// escurecer, tonalizar por tipo) usam matrizes afins sobre esses tons.
library;

import 'package:flutter/widgets.dart';

// Modos de cor: verde clássico do GB ou colorido SGB.
enum PaletteMode { gb, sgb }

/// Os quatro tons canônicos usados pelo modo GB (do mais claro ao mais escuro).
class GbTones {
  GbTones._();
  // Fonte única: espelha tools/palette.py (tons DMG 0..3).
  static const lightest = Color(0xFF9BBC0F);
  static const light = Color(0xFF8BAC0F);
  static const dark = Color(0xFF306230);
  static const darkest = Color(0xFF0F380F);

  static const list = <Color>[lightest, light, dark, darkest];
}

/// Modo de paleta ativo na árvore de widgets.
///
/// [PaletteService.apply] coloca o escopo ao redor da tela para que widgets,
/// sprites e efeitos resolvam cores exatas de [GbTones] no modo GB.
class PaletteModeScope extends InheritedWidget {
  const PaletteModeScope({
    super.key,
    required this.mode,
    required super.child,
  });

  final PaletteMode mode;

  static PaletteMode? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PaletteModeScope>()?.mode;

  static PaletteMode of(BuildContext context) =>
      maybeOf(context) ?? PaletteMode.sgb;

  @override
  bool updateShouldNotify(PaletteModeScope oldWidget) => mode != oldWidget.mode;
}

// Utilitário estático para resolver cores e criar filtros.
class PaletteService {
  PaletteService._();

  static const List<double> _identity = <double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  // Matriz que inverte as cores RGB mantendo o alpha.
  static const List<double> _invert = <double>[
    -1, 0, 0, 0, 255, //
    0, -1, 0, 0, 255, //
    0, 0, -1, 0, 255, //
    0, 0, 0, 1, 0, //
  ];

  /// Filtro que não altera nada.
  static const ColorFilter none = ColorFilter.matrix(_identity);

  // Extrai um canal RGB como inteiro de 0 a 255.
  static int _channel(Color c, int shift) => switch (shift) {
        0 => (c.r * 255.0).round(),
        1 => (c.g * 255.0).round(),
        _ => (c.b * 255.0).round(),
      };

  /// Índice 0..3 em [GbTones] para uma cor RGB.
  ///
  /// Tons DMG exatos são preservados. Outras cores caem no tom mais próximo
  /// pela luminosidade HSL, o que mantém contraste previsível na UI.
  static int toneIndexFor(Color color) {
    final r = _channel(color, 0);
    final g = _channel(color, 1);
    final b = _channel(color, 2);
    for (var i = 0; i < GbTones.list.length; i++) {
      final t = GbTones.list[i];
      if (_channel(t, 0) == r && _channel(t, 1) == g && _channel(t, 2) == b) {
        return i;
      }
    }
    final mx = r > g ? (r > b ? r : b) : (g > b ? g : b);
    final mn = r < g ? (r < b ? r : b) : (g < b ? g : b);
    final lightness = (mx + mn) / 510.0;
    if (lightness >= 0.84) return 0;
    if (lightness >= 0.55) return 1;
    if (lightness >= 0.30) return 2;
    return 3;
  }

  /// Converte [color] para um tom exato de [GbTones], preservando alpha.
  static Color gbTone(Color color) {
    final tone = GbTones.list[toneIndexFor(color)];
    if (color.a >= 1.0) return tone;
    return tone.withValues(alpha: color.a);
  }

  /// Resolve [color] conforme o [mode] ativo; em GB usa [gbTone].
  static Color resolveColor(PaletteMode mode, Color color) =>
      mode == PaletteMode.gb ? gbTone(color) : color;

  /// Igual a [resolveColor], lendo o escopo de paleta do [context].
  static Color colorOf(BuildContext context, Color color) =>
      resolveColor(PaletteModeScope.of(context), color);

  // Resolve um sistema linear por eliminação de Gauss.
  static List<double> _solve(List<List<double>> a, List<double> b) {
    final n = b.length;
    final m = [
      for (var i = 0; i < n; i++) [...a[i], b[i]],
    ];
    for (var col = 0; col < n; col++) {
      var pivot = col;
      for (var row = col + 1; row < n; row++) {
        if (m[row][col].abs() > m[pivot][col].abs()) pivot = row;
      }
      if (m[pivot][col].abs() < 1e-9) {
        throw StateError('Matriz de paleta singular');
      }
      final tmp = m[col];
      m[col] = m[pivot];
      m[pivot] = tmp;
      final d = m[col][col];
      for (var j = col; j <= n; j++) {
        m[col][j] /= d;
      }
      for (var row = 0; row < n; row++) {
        if (row == col) continue;
        final f = m[row][col];
        if (f == 0) continue;
        for (var j = col; j <= n; j++) {
          m[row][j] -= f * m[col][j];
        }
      }
    }
    return [for (var i = 0; i < n; i++) m[i][n]];
  }

  /// Matriz afim que mapeia os quatro tons DMG exatos para [targets].
  static List<double> _toneMatrix(List<int> targets) {
    assert(targets.length == 4);
    final input = [
      for (final t in GbTones.list)
        [
          _channel(t, 0).toDouble(),
          _channel(t, 1).toDouble(),
          _channel(t, 2).toDouble(),
          1.0,
        ],
    ];
    final r = _solve(input, [
      for (final t in targets) _channel(GbTones.list[t], 0).toDouble(),
    ]);
    final g = _solve(input, [
      for (final t in targets) _channel(GbTones.list[t], 1).toDouble(),
    ]);
    final b = _solve(input, [
      for (final t in targets) _channel(GbTones.list[t], 2).toDouble(),
    ]);
    return <double>[
      ...r, //
      ...g, //
      ...b, //
      0, 0, 0, 1, 0, //
    ];
  }

  /// Filtro exato que troca cada tom DMG por `GbTones.list[targets[tone]]`.
  static ColorFilter gbToneFilter(List<int> targets) =>
      ColorFilter.matrix(_toneMatrix(targets));

  /// Inverte os tons (0↔3, 1↔2). Em GB usa a matriz exata da paleta DMG.
  static ColorFilter invert({PaletteMode mode = PaletteMode.sgb}) =>
      mode == PaletteMode.gb
          ? gbToneFilter(const [3, 2, 1, 0])
          : const ColorFilter.matrix(_invert);

  /// Escurece em [steps] degraus (1..3).
  static ColorFilter darken(
    int steps, {
    PaletteMode mode = PaletteMode.sgb,
  }) {
    if (mode == PaletteMode.gb) {
      final s = steps.clamp(1, 3);
      return gbToneFilter([for (var i = 0; i < 4; i++) (i + s).clamp(0, 3)]);
    }
    final f = switch (steps) {
      1 => 0.72,
      2 => 0.52,
      _ => 0.36,
    };
    return ColorFilter.matrix(<double>[
      f, 0, 0, 0, 0, //
      0, f, 0, 0, 0, //
      0, 0, f, 0, 0, //
      0, 0, 0, 1, 0, //
    ]);
  }

  /// Mistura as cores com [color] em [amount] (0..1). Usado por tipo:
  /// azul = gelo, roxo = veneno, laranja = fogo, etc.
  static ColorFilter tint(
    Color color,
    double amount, {
    PaletteMode mode = PaletteMode.sgb,
  }) {
    final a = amount.clamp(0.0, 1.0);
    if (mode == PaletteMode.gb) {
      return gbToneFilter([
        for (final tone in GbTones.list)
          toneIndexFor(Color.lerp(tone, color, a)!),
      ]);
    }
    final inv = 1 - a;
    final r = color.r * 255.0;
    final g = color.g * 255.0;
    final b = color.b * 255.0;
    return ColorFilter.matrix(<double>[
      inv, 0, 0, 0, r * a, //
      0, inv, 0, 0, g * a, //
      0, 0, inv, 0, b * a, //
      0, 0, 0, 1, 0, //
    ]);
  }

  /// Aumenta contraste (preto/branco mais fortes) sem trocar a paleta.
  static ColorFilter highContrast() {
    const f = 1.4;
    const t = 128 * (1 - f);
    return const ColorFilter.matrix(<double>[
      f, 0, 0, 0, t, //
      0, f, 0, 0, t, //
      0, 0, f, 0, t, //
      0, 0, 0, 1, 0, //
    ]);
  }

  /// Aplica o modo de cor e contraste a [child].
  static Widget apply(
    PaletteMode mode,
    Widget child, {
    Key? key,
    bool highContrast = false,
  }) {
    Widget result = child;
    if (highContrast) {
      result = ColorFiltered(
          colorFilter: PaletteService.highContrast(), child: result);
    }
    if (mode != PaletteMode.sgb) {
      result = PaletteModeScope(mode: mode, child: result);
    }
    return key == null ? result : KeyedSubtree(key: key, child: result);
  }
}
