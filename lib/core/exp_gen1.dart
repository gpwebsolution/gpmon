/// Experiência e curvas de crescimento da Gen 1.
///
/// Fonte: `data/growth_rates.asm` e `engine/pokemon/experience.asm`.
/// A Gen 1 tem **6** curvas dentro de 4 famílias, mais as variantes
/// "slightly fast/slow":
///   Medium Fast = n³
///   Slightly Fast = (3/4)n³ + 10n² - 30
///   Slightly Slow = (3/4)n³ + 20n² - 70
///   Medium Slow = (6/5)n³ - 15n² + 100n - 140
///   Fast = (4/5)n³
///   Slow = (5/4)n³
library;

enum GrowthRate {
  mediumFast,
  slightlyFast,
  slightlySlow,
  mediumSlow,
  fast,
  slow,
}

class ExpGen1 {
  const ExpGen1._();

  static const int maxLevel = 100;

  static int expForLevel(GrowthRate growth, int level) {
    if (level <= 1) return 0;
    final n = level;
    final cube = n * n * n;
    final square = n * n;
    final value = switch (growth) {
      GrowthRate.mediumFast => cube,
      GrowthRate.slightlyFast => (cube * 3) ~/ 4 + 10 * square - 30,
      GrowthRate.slightlySlow => (cube * 3) ~/ 4 + 20 * square - 70,
      GrowthRate.mediumSlow => (cube * 6) ~/ 5 - 15 * square + 100 * n - 140,
      GrowthRate.fast => (cube * 4) ~/ 5,
      GrowthRate.slow => (cube * 5) ~/ 4,
    };
    return value < 0 ? 0 : value;
  }

  static int levelForExp(GrowthRate growth, int exp) {
    var level = 1;
    while (level < maxLevel && expForLevel(growth, level + 1) <= exp) {
      level++;
    }
    return level;
  }

  /// Exp ganha ao derrotar um Pokémon. `participants` divide o total.
  static int expGain({
    required int baseExp,
    required int defeatedLevel,
    required int participants,
    bool trainerBattle = false,
  }) {
    var gain = (baseExp * defeatedLevel) ~/ 7;
    if (trainerBattle) gain = gain + gain ~/ 2;
    if (participants > 1) gain = gain ~/ participants;
    return gain;
  }
}
