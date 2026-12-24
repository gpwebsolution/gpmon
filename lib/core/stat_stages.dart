/// Estágios de atributo da Gen 1.
///
/// Fonte: `data/battle/stat_modifiers.asm` do pret/pokered. A tabela é fixa
/// (não é a fórmula 2±s da Gen 2+): -6..+6 → 25,28,33,40,50,66,100,150,200,
/// 250,300,350,400 sobre 100. Precisão/evasão usam a MESMA tabela no Red.
library;

// Aplica estágios de -6 a +6 aos atributos como no Red.
class StatStages {
  const StatStages._();

  // Tabela fixa do Red: numeradores para estágios -6..+6 (sobre 100).
  static const List<int> _numerators = [
    25,
    28,
    33,
    40,
    50,
    66,
    100,
    150,
    200,
    250,
    300,
    350,
    400,
  ];

  static const int _denominator = 100;
  static const int min = -6;
  static const int max = 6;

  /// Aplica o estágio a um atributo, truncando como o motor do Red.
  // Limita o estágio e multiplica o atributo pelo numerador da tabela.
  static int apply(int stat, int stage) {
    final index = stage.clamp(min, max) + 6;
    return (stat * _numerators[index]) ~/ _denominator;
  }

  /// Precisão final após estágios de precisão e evasão.
  ///
  /// O Red calcula `accuracy * ratio(accStage) / 100 * ratio(-evaStage) / 100`,
  /// truncando a cada passo, mínimo 1 e teto 255.
  static int accuracyAfterStages(int accuracy, int accStage, int evaStage) {
    var result = accuracy;
    // Primeiro aplica o estágio de precisão do atacante.
    result =
        (result * _numerators[accStage.clamp(min, max) + 6]) ~/ _denominator;
    // Depois aplica a evasão do alvo com sinal invertido.
    result =
        (result * _numerators[(-evaStage).clamp(min, max) + 6]) ~/ _denominator;
    // Precisão final fica sempre entre 1 e 255.
    if (result < 1) return 1;
    if (result > 255) return 255;
    return result;
  }
}
