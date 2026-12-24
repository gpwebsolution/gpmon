/// Tabela de tipos da Gen 1.
///
/// Fonte: `data/types/type_matchups.asm` do pret/pokered (lida em 2026-12-11).
/// Fatores são escalados por 10, como no motor do Red: 20 = supereficaz,
/// 15 = mais eficaz, 10 = neutro, 5 = pouco eficaz, 0 = sem efeito.
library;

// Os 15 tipos existentes na Gen 1 (sem tipos de gerações seguintes).
enum PokemonType {
  normal,
  fighting,
  flying,
  poison,
  ground,
  rock,
  bug,
  ghost,
  fire,
  water,
  grass,
  electric,
  psychic,
  ice,
  dragon,
}

// Um par atacante/defensor com seu fator na escala 10.
class TypeEffect {
  const TypeEffect(this.attacker, this.defender, this.factor);

  final PokemonType attacker;
  final PokemonType defender;
  final int factor;
}

/// Entradas explícitas do pokered. O que não está aqui é neutro (10).
// Lista do ROM; pares ausentes são neutros (fator 10).
const typeEffects = <TypeEffect>[
  TypeEffect(PokemonType.water, PokemonType.fire, 20),
  TypeEffect(PokemonType.fire, PokemonType.grass, 20),
  TypeEffect(PokemonType.fire, PokemonType.ice, 20),
  TypeEffect(PokemonType.grass, PokemonType.water, 20),
  TypeEffect(PokemonType.electric, PokemonType.water, 20),
  TypeEffect(PokemonType.water, PokemonType.rock, 20),
  TypeEffect(PokemonType.ground, PokemonType.flying, 0),
  TypeEffect(PokemonType.water, PokemonType.water, 5),
  TypeEffect(PokemonType.fire, PokemonType.fire, 5),
  TypeEffect(PokemonType.electric, PokemonType.electric, 5),
  TypeEffect(PokemonType.ice, PokemonType.ice, 5),
  TypeEffect(PokemonType.grass, PokemonType.grass, 5),
  TypeEffect(PokemonType.psychic, PokemonType.psychic, 5),
  TypeEffect(PokemonType.fire, PokemonType.water, 5),
  TypeEffect(PokemonType.grass, PokemonType.fire, 5),
  TypeEffect(PokemonType.water, PokemonType.grass, 5),
  TypeEffect(PokemonType.electric, PokemonType.grass, 5),
  TypeEffect(PokemonType.normal, PokemonType.rock, 5),
  TypeEffect(PokemonType.normal, PokemonType.ghost, 0),
  TypeEffect(PokemonType.ghost, PokemonType.ghost, 20),
  TypeEffect(PokemonType.fire, PokemonType.bug, 20),
  TypeEffect(PokemonType.fire, PokemonType.rock, 5),
  TypeEffect(PokemonType.water, PokemonType.ground, 20),
  TypeEffect(PokemonType.electric, PokemonType.ground, 0),
  TypeEffect(PokemonType.electric, PokemonType.flying, 20),
  TypeEffect(PokemonType.grass, PokemonType.ground, 20),
  TypeEffect(PokemonType.grass, PokemonType.bug, 5),
  TypeEffect(PokemonType.grass, PokemonType.poison, 5),
  TypeEffect(PokemonType.grass, PokemonType.rock, 20),
  TypeEffect(PokemonType.grass, PokemonType.flying, 5),
  TypeEffect(PokemonType.ice, PokemonType.water, 5),
  TypeEffect(PokemonType.ice, PokemonType.grass, 20),
  TypeEffect(PokemonType.ice, PokemonType.ground, 20),
  TypeEffect(PokemonType.ice, PokemonType.flying, 20),
  TypeEffect(PokemonType.fighting, PokemonType.normal, 20),
  TypeEffect(PokemonType.fighting, PokemonType.poison, 5),
  TypeEffect(PokemonType.fighting, PokemonType.flying, 5),
  TypeEffect(PokemonType.fighting, PokemonType.psychic, 5),
  TypeEffect(PokemonType.fighting, PokemonType.bug, 5),
  TypeEffect(PokemonType.fighting, PokemonType.rock, 20),
  TypeEffect(PokemonType.fighting, PokemonType.ice, 20),
  TypeEffect(PokemonType.fighting, PokemonType.ghost, 0),
  TypeEffect(PokemonType.poison, PokemonType.grass, 20),
  TypeEffect(PokemonType.poison, PokemonType.poison, 5),
  TypeEffect(PokemonType.poison, PokemonType.ground, 5),
  TypeEffect(PokemonType.poison, PokemonType.bug, 20),
  TypeEffect(PokemonType.poison, PokemonType.rock, 5),
  TypeEffect(PokemonType.poison, PokemonType.ghost, 5),
  TypeEffect(PokemonType.ground, PokemonType.fire, 20),
  TypeEffect(PokemonType.ground, PokemonType.electric, 20),
  TypeEffect(PokemonType.ground, PokemonType.grass, 5),
  TypeEffect(PokemonType.ground, PokemonType.bug, 5),
  TypeEffect(PokemonType.ground, PokemonType.rock, 20),
  TypeEffect(PokemonType.ground, PokemonType.poison, 20),
  TypeEffect(PokemonType.flying, PokemonType.electric, 5),
  TypeEffect(PokemonType.flying, PokemonType.fighting, 20),
  TypeEffect(PokemonType.flying, PokemonType.bug, 20),
  TypeEffect(PokemonType.flying, PokemonType.grass, 20),
  TypeEffect(PokemonType.flying, PokemonType.rock, 5),
  TypeEffect(PokemonType.psychic, PokemonType.fighting, 20),
  TypeEffect(PokemonType.psychic, PokemonType.poison, 20),
  TypeEffect(PokemonType.bug, PokemonType.fire, 5),
  TypeEffect(PokemonType.bug, PokemonType.grass, 20),
  TypeEffect(PokemonType.bug, PokemonType.fighting, 5),
  TypeEffect(PokemonType.bug, PokemonType.flying, 5),
  TypeEffect(PokemonType.bug, PokemonType.psychic, 20),
  TypeEffect(PokemonType.bug, PokemonType.ghost, 5),
  TypeEffect(PokemonType.bug, PokemonType.poison, 20),
  TypeEffect(PokemonType.rock, PokemonType.fire, 20),
  TypeEffect(PokemonType.rock, PokemonType.fighting, 5),
  TypeEffect(PokemonType.rock, PokemonType.ground, 5),
  TypeEffect(PokemonType.rock, PokemonType.flying, 20),
  TypeEffect(PokemonType.rock, PokemonType.bug, 20),
  TypeEffect(PokemonType.rock, PokemonType.ice, 20),
  TypeEffect(PokemonType.ghost, PokemonType.normal, 0),
  TypeEffect(PokemonType.ghost, PokemonType.psychic, 0),
  TypeEffect(PokemonType.fire, PokemonType.dragon, 5),
  TypeEffect(PokemonType.water, PokemonType.dragon, 5),
  TypeEffect(PokemonType.electric, PokemonType.dragon, 5),
  TypeEffect(PokemonType.grass, PokemonType.dragon, 5),
  TypeEffect(PokemonType.ice, PokemonType.dragon, 20),
  TypeEffect(PokemonType.dragon, PokemonType.dragon, 20),
];

// Funções para consultar a tabela de tipos.
class TypeChart {
  const TypeChart._();

  static const int neutral = 10;

  /// Fator de um único par (escala 10). Neutro quando não há entrada.
  static int factorOf(PokemonType attacker, PokemonType defender) {
    // Procura o par exato; se não encontrar, retorna neutro.
    for (final effect in typeEffects) {
      if (effect.attacker == attacker && effect.defender == defender) {
        return effect.factor;
      }
    }
    return neutral;
  }

  /// Efetividade usada pela IA da Gen 1 (`AIGetTypeEffectiveness`).
  ///
  /// Dois bugs fiéis ao Red:
  /// - neutro vale **16** (o asm inicializa `$10`, não `EFFECTIVE=10`);
  /// - usa só o **primeiro** par que casa na tabela, sem multiplicar tipos.
  static int aiFactor(
    PokemonType attacker,
    List<PokemonType> defenderTypes,
  ) {
    // Retorna o primeiro par que casar, ignorando multiplicação de tipos.
    for (final effect in typeEffects) {
      if (effect.attacker == attacker &&
          defenderTypes.contains(effect.defender)) {
        return effect.factor;
      }
    }
    return 16;
  }

  /// Gen 1: físico/especial é decidido pelo **tipo** do golpe.
  static bool isPhysical(PokemonType type) {
    // Fogo, água, grama, elétrico, psíquico, gelo e dragão são especiais.
    switch (type) {
      case PokemonType.fire:
      case PokemonType.water:
      case PokemonType.grass:
      case PokemonType.electric:
      case PokemonType.psychic:
      case PokemonType.ice:
      case PokemonType.dragon:
        return false;
      case PokemonType.normal:
      case PokemonType.fighting:
      case PokemonType.flying:
      case PokemonType.poison:
      case PokemonType.ground:
      case PokemonType.rock:
      case PokemonType.bug:
      case PokemonType.ghost:
        return true;
    }
  }

  // Todo tipo que não é especial é físico na Gen 1.
  static bool isSpecial(PokemonType type) => !isPhysical(type);

  /// Aplica a efetividade a um dano, truncando após cada tipo do defensor
  /// (mesma ordem do motor do Red).
  static int applyToDamage(
    int damage,
    PokemonType attacker,
    List<PokemonType> defenderTypes,
  ) {
    var result = damage;
    // Trunca o dano após cada tipo do defensor, como no Red.
    for (final defender in defenderTypes) {
      result = (result * factorOf(attacker, defender)) ~/ 10;
    }
    return result;
  }
}
