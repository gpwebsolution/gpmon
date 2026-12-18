/// Paleta e filtros de cor no estilo Game Boy.
///
/// O jogo é desenhado em cores (GBC) mas pode ser convertido para a paleta
/// verde de 4 tons do Game Boy clássico. Os efeitos de batalha (inverter,
/// escurecer, tonalizar por tipo, flash branco) usam [ColorFilter.matrix],
/// que é barato e não realoca por frame.
library;

import 'package:flutter/widgets.dart';

enum PaletteMode { gb, gbc }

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
/// [PaletteService.apply] coloca o escopo ao redor da tela para que sprites
/// saibam se devem usar a paleta colorida (GBC) ou o PNG DMG original (GB).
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
      maybeOf(context) ?? PaletteMode.gbc;

  @override
  bool updateShouldNotify(PaletteModeScope oldWidget) => mode != oldWidget.mode;
}

class PaletteService {
  PaletteService._();

  static const List<double> _identity = <double>[
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  static const List<double> _invert = <double>[
    -1, 0, 0, 0, 255, //
    0, -1, 0, 0, 255, //
    0, 0, -1, 0, 255, //
    0, 0, 0, 1, 0, //
  ];

  static const List<double> _grayscale = <double>[
    0.299, 0.587, 0.114, 0, 0, //
    0.299, 0.587, 0.114, 0, 0, //
    0.299, 0.587, 0.114, 0, 0, //
    0, 0, 0, 1, 0, //
  ];

  /// Filtro que não altera nada.
  static const ColorFilter none = ColorFilter.matrix(_identity);

  static ColorFilter invert() => const ColorFilter.matrix(_invert);

  /// Dessatura a cena (usado por efeitos de pedra/nevoeiro).
  static ColorFilter grayscale() => const ColorFilter.matrix(_grayscale);

  /// Escurece em [steps] degraus (1..3).
  static ColorFilter darken(int steps) {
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
  static ColorFilter tint(Color color, double amount) {
    final a = amount.clamp(0.0, 1.0);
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

  /// Aproxima a tela do branco em [amount] (0..1).
  static ColorFilter whiteFlash(double amount) {
    final a = amount.clamp(0.0, 1.0);
    final f = 1 - a;
    return ColorFilter.matrix(<double>[
      f, 0, 0, 0, 255 * a, //
      0, f, 0, 0, 255 * a, //
      0, 0, f, 0, 255 * a, //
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

  /// Converte uma cor qualquer para o tom GB mais próximo.
  static Color mapToGb(Color color) {
    final lum = _luminance(color);
    var best = GbTones.lightest;
    var bestDistance = double.infinity;
    for (final tone in GbTones.list) {
      final d = (_luminance(tone) - lum).abs();
      if (d < bestDistance) {
        bestDistance = d;
        best = tone;
      }
    }
    return best;
  }

  static double _luminance(Color c) =>
      0.299 * c.r * 255.0 + 0.587 * c.g * 255.0 + 0.114 * c.b * 255.0;

  /// Filtro aproximado para o modo GB (dessatura e puxa para o verde).
  static ColorFilter gbFilter() {
    const tintR = 0.10;
    const tintG = 0.16;
    const tintB = 0.10;
    final r = GbTones.light.r;
    final g = GbTones.light.g;
    final b = GbTones.light.b;
    return ColorFilter.matrix(<double>[
      0.299 * (1 - tintR),
      0.587 * (1 - tintR),
      0.114 * (1 - tintR),
      0,
      r * tintR * 255,
      0.299 * (1 - tintG),
      0.587 * (1 - tintG),
      0.114 * (1 - tintG),
      0,
      g * tintG * 255,
      0.299 * (1 - tintB),
      0.587 * (1 - tintB),
      0.114 * (1 - tintB),
      0,
      b * tintB * 255,
      0,
      0,
      0,
      1,
      0,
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
    if (mode != PaletteMode.gbc) {
      result = ColorFiltered(colorFilter: gbFilter(), child: result);
    }
    if (highContrast) {
      result = ColorFiltered(
          colorFilter: PaletteService.highContrast(), child: result);
    }
    if (mode != PaletteMode.gbc) {
      result = PaletteModeScope(mode: mode, child: result);
    }
    return key == null ? result : KeyedSubtree(key: key, child: result);
  }
}
