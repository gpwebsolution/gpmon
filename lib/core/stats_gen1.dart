/// Atributos da Gen 1: DVs, Stat Exp e cálculo de stats.
///
/// Fontes: `data/pokemon/base_stats/*.asm` e
/// `constants/battle_constants.asm` (`ATKDEFDV_TRAINER`, `SPDSPCDV_TRAINER`).
library;

import 'dart:math';

// DVs são os "genes" da Gen 1: valores de 0 a 15 por atributo.
class Dvs {
  const Dvs({
    required this.attack,
    required this.defense,
    required this.speed,
    required this.special,
  });

  final int attack;
  final int defense;
  final int speed;
  final int special;

  /// DVs de Pokémon de treinador: Atk 9, Def 8, Spd 8, Spc 8.
  // Pokémon de treinadores usam estes DVs fixos definidos no Red.
  static const Dvs trainer = Dvs(
    attack: 9,
    defense: 8,
    speed: 8,
    special: 8,
  );

  /// O DV de HP é formado pelos bits menos significativos dos outros quatro.
  // O DV de HP junta o bit menos significativo de cada um dos outros DVs.
  int get hp =>
      ((attack & 1) << 3) |
      ((defense & 1) << 2) |
      ((speed & 1) << 1) |
      (special & 1);

  // Cria uma cópia trocando apenas os DVs informados.
  Dvs copyWith({
    int? attack,
    int? defense,
    int? speed,
    int? special,
  }) =>
      Dvs(
        attack: attack ?? this.attack,
        defense: defense ?? this.defense,
        speed: speed ?? this.speed,
        special: special ?? this.special,
      );
}

// Stat Exp acumula pontos que aumentam os atributos.
class StatExp {
  const StatExp({
    this.attack = 0,
    this.defense = 0,
    this.speed = 0,
    this.special = 0,
  });

  final int attack;
  final int defense;
  final int speed;
  final int special;

  // Cada Stat Exp vai de 0 até 65535 no jogo original.
  static const int max = 65535;

  static int _clamp(int value) => value.clamp(0, max);

  // Soma os ganhos e limita cada atributo ao máximo.
  StatExp gain({
    required int attack,
    required int defense,
    required int speed,
    required int special,
  }) =>
      StatExp(
        attack: _clamp(this.attack + attack),
        defense: _clamp(this.defense + defense),
        speed: _clamp(this.speed + speed),
        special: _clamp(this.special + special),
      );
}

class StatsGen1 {
  const StatsGen1._();

  static const int maxStat = 999;

  // Fórmula de HP: base*nível/100 + nível + 10.
  static int hp({
    required int base,
    required int dv,
    required int statExp,
    required int level,
  }) {
    final value = _baseTerm(base, dv, statExp) * level ~/ 100 + level + 10;
    return min(value, maxStat);
  }

  // Fórmula dos outros atributos: base*nível/100 + 5.
  static int other({
    required int base,
    required int dv,
    required int statExp,
    required int level,
  }) {
    final value = _baseTerm(base, dv, statExp) * level ~/ 100 + 5;
    return min(value, maxStat);
  }

  // Parte base: (base + DV) * 2 + raiz quadrada da Stat Exp / 4.
  static int _baseTerm(int base, int dv, int statExp) {
    final expTerm = _ceilSqrt(statExp) ~/ 4;
    return (base + dv) * 2 + expTerm;
  }

  /// `ceil(sqrt(n))` inteiro, sem erro de ponto flutuante.
  // Raiz quadrada arredondada para cima, sem erro de ponto flutuante.
  static int _ceilSqrt(int n) {
    if (n <= 0) return 0;
    var root = sqrt(n).floor();
    while (root * root < n) {
      root++;
    }
    return root;
  }
}
