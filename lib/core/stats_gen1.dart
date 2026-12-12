/// Atributos da Gen 1: DVs, Stat Exp e cálculo de stats.
///
/// Fontes: `data/pokemon/base_stats/*.asm` e
/// `constants/battle_constants.asm` (`ATKDEFDV_TRAINER`, `SPDSPCDV_TRAINER`).
library;

import 'dart:math';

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
  static const Dvs trainer = Dvs(
    attack: 9,
    defense: 8,
    speed: 8,
    special: 8,
  );

  /// O DV de HP é formado pelos bits menos significativos dos outros quatro.
  int get hp =>
      ((attack & 1) << 3) |
      ((defense & 1) << 2) |
      ((speed & 1) << 1) |
      (special & 1);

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

  static const int max = 65535;

  static int _clamp(int value) => value.clamp(0, max);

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

  static int hp({
    required int base,
    required int dv,
    required int statExp,
    required int level,
  }) {
    final value = _baseTerm(base, dv, statExp) * level ~/ 100 + level + 10;
    return min(value, maxStat);
  }

  static int other({
    required int base,
    required int dv,
    required int statExp,
    required int level,
  }) {
    final value = _baseTerm(base, dv, statExp) * level ~/ 100 + 5;
    return min(value, maxStat);
  }

  static int _baseTerm(int base, int dv, int statExp) {
    final expTerm = _ceilSqrt(statExp) ~/ 4;
    return (base + dv) * 2 + expTerm;
  }

  /// `ceil(sqrt(n))` inteiro, sem erro de ponto flutuante.
  static int _ceilSqrt(int n) {
    if (n <= 0) return 0;
    var root = sqrt(n).floor();
    while (root * root < n) {
      root++;
    }
    return root;
  }
}
