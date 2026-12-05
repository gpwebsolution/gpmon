/// Dados estáticos do jogo: tipos, golpes, espécies e itens.
library;
import 'package:flutter/painting.dart' show Color;

enum ElementType { normal, fire, water, grass }

extension ElementTypeX on ElementType {
  String get label => switch (this) {
        ElementType.normal => 'NORMAL',
        ElementType.fire => 'FOGO',
        ElementType.water => 'ÁGUA',
        ElementType.grass => 'PLANTA',
      };

  Color get color => switch (this) {
        ElementType.normal => const Color(0xFF909090),
        ElementType.fire => const Color(0xFFE05020),
        ElementType.water => const Color(0xFF3070E0),
        ElementType.grass => const Color(0xFF38A038),
      };
}

/// Condições de status que persistem no tempo (e no save).
enum Status { none, poison, burn, paralysis, sleep, freeze }

extension StatusX on Status {
  String get label => switch (this) {
        Status.none => '',
        Status.poison => 'envenenado',
        Status.burn => 'queimado',
        Status.paralysis => 'paralisado',
        Status.sleep => 'dormindo',
        Status.freeze => 'congelado',
      };

  /// Rótulo curto para a caixa de informações.
  String get short => switch (this) {
        Status.none => '',
        Status.poison => 'PSN',
        Status.burn => 'BRN',
        Status.paralysis => 'PAR',
        Status.sleep => 'SLP',
        Status.freeze => 'FRZ',
      };
}

/// Estágios de atributo (-6..+6), redefinidos ao trocar de criatura.
enum StatKind { attack, defense, speed, accuracy, evasion }

extension StatKindX on StatKind {
  String get label => switch (this) {
        StatKind.attack => 'Ataque',
        StatKind.defense => 'Defesa',
        StatKind.speed => 'Velocidade',
        StatKind.accuracy => 'Precisão',
        StatKind.evasion => 'Evasão',
      };
}

/// Curvas de experiência por espécie.
enum Growth { fast, medium, slow }

/// Como uma espécie evolui.
enum EvoMethod { level, stone, trade }

/// Tabela de vantagens: Fogo > Planta > Água > Fogo.
double typeMultiplier(ElementType attack, ElementType defense) {
  if (attack == ElementType.normal || defense == ElementType.normal) return 1.0;
  if (attack == defense) return 0.5;
  const strong = {
    ElementType.fire: ElementType.grass,
    ElementType.grass: ElementType.water,
    ElementType.water: ElementType.fire,
  };
  return strong[attack] == defense ? 2.0 : 0.5;
}

class Move {
  final String id;
  final String name;
  final ElementType type;
  final int power;
  final int accuracy;
  final int pp;
  final int priority;
  final Status? inflicts;
  final int inflictChance; // em %
  final StatKind? stat;
  final int statDelta;
  final bool targetSelf;
  final int minHits;
  final int maxHits;
  final bool highCrit;
  final int recoil; // % do dano causado
  final int drain; // % do dano causado que cura
  const Move(
    this.id,
    this.name,
    this.type,
    this.power,
    this.accuracy,
    this.pp, {
    this.priority = 0,
    this.inflicts,
    this.inflictChance = 0,
    this.stat,
    this.statDelta = 0,
    this.targetSelf = false,
    this.minHits = 1,
    this.maxHits = 1,
    this.highCrit = false,
    this.recoil = 0,
    this.drain = 0,
  });

  bool get damaging => power > 0;
  bool get multiHit => maxHits > 1;
}

class Learn {
  final int level;
  final String move;
  const Learn(this.level, this.move);
}

class Species {
  final String id;
  final String name;
  final ElementType type;
  final int hp, atk, def, spd;
  final int xpYield;
  final String? evolvesTo;
  final int evolveLevel;
  final List<Learn> learnset;
  final Growth growth;
  final EvoMethod evoMethod;
  final String? evolveItem;
  const Species({
    required this.id,
    required this.name,
    required this.type,
    required this.hp,
    required this.atk,
    required this.def,
    required this.spd,
    required this.xpYield,
    required this.learnset,
    this.evolvesTo,
    this.evolveLevel = 0,
    this.growth = Growth.medium,
    this.evoMethod = EvoMethod.level,
    this.evolveItem,
  });

  String get frontAsset => 'assets/images/creatures/${id}_front.png';
  String get backAsset => 'assets/images/creatures/${id}_back.png';
}

class Item {
  final String id;
  final String name;
  final String desc;
  const Item(this.id, this.name, this.desc);
}

class Data {
  static const moves = <String, Move>{
    'investida': Move('investida', 'Investida', ElementType.normal, 40, 100, 35),
    'rabada': Move('rabada', 'Rabada', ElementType.normal, 50, 95, 25),
    'mordida': Move('mordida', 'Mordida', ElementType.normal, 60, 100, 15),
    'brasa': Move('brasa', 'Brasa', ElementType.fire, 40, 100, 25,
        inflicts: Status.burn, inflictChance: 10),
    'lanca': Move('lanca', 'Lança-Chamas', ElementType.fire, 70, 90, 10,
        inflicts: Status.burn, inflictChance: 10),
    'jato': Move('jato', 'Jato Dágua', ElementType.water, 40, 100, 25),
    'hidro': Move('hidro', 'Hidropulso', ElementType.water, 65, 90, 10),
    'vinha': Move('vinha', 'Chicote de Vinha', ElementType.grass, 45, 100, 25),
    'folha': Move('folha', 'Folha Navalha', ElementType.grass, 55, 95, 20,
        highCrit: true),
    'rapido': Move('rapido', 'Ataque Rápido', ElementType.normal, 40, 100, 30,
        priority: 1),
    'furia': Move('furia', 'Fúria', ElementType.normal, 15, 85, 20,
        minHits: 2, maxHits: 5),
    'sonifero': Move('sonifero', 'Sonífero', ElementType.normal, 0, 75, 15,
        inflicts: Status.sleep, inflictChance: 100),
    'estatica': Move('estatica', 'Estática', ElementType.normal, 0, 90, 20,
        inflicts: Status.paralysis, inflictChance: 100),
    'veneno': Move('veneno', 'Ferrão Venenoso', ElementType.grass, 20, 90, 20,
        inflicts: Status.poison, inflictChance: 40),
    'congelar': Move('congelar', 'Raio Gelado', ElementType.water, 55, 90, 10,
        inflicts: Status.freeze, inflictChance: 10),
    'absorver': Move('absorver', 'Absorver', ElementType.grass, 40, 100, 20,
        drain: 50),
    'impulso': Move('impulso', 'Ímpeto', ElementType.normal, 70, 90, 15,
        recoil: 25),
    'agilidade': Move('agilidade', 'Agilidade', ElementType.normal, 0, 100, 30,
        stat: StatKind.speed, statDelta: 2, targetSelf: true),
    'encolher': Move('encolher', 'Encolher', ElementType.normal, 0, 100, 30,
        stat: StatKind.defense, statDelta: 1, targetSelf: true),
    'grito': Move('grito', 'Grito', ElementType.normal, 0, 100, 40,
        stat: StatKind.attack, statDelta: -1),
    'medo': Move('medo', 'Olhar Amedrontador', ElementType.normal, 0, 100, 20,
        stat: StatKind.defense, statDelta: -2),
  };

  /// Golpe usado quando todos os PP acabam.
  static const struggle =
      Move('struggle', 'Esforço', ElementType.normal, 35, 100, 1);

  static const species = <String, Species>{
    'brasito': Species(
      id: 'brasito', name: 'Brasito', type: ElementType.fire,
      hp: 39, atk: 52, def: 43, spd: 65, xpYield: 62,
      growth: Growth.medium,
      evolvesTo: 'chamarao', evolveLevel: 12,
      learnset: [
        Learn(1, 'investida'), Learn(1, 'brasa'), Learn(6, 'rapido'),
        Learn(10, 'mordida'), Learn(14, 'lanca'), Learn(18, 'impulso'),
        Learn(22, 'agilidade'),
      ],
    ),
    'chamarao': Species(
      id: 'chamarao', name: 'Chamarão', type: ElementType.fire,
      hp: 58, atk: 64, def: 58, spd: 80, xpYield: 142,
      growth: Growth.medium,
      learnset: [
        Learn(1, 'investida'), Learn(1, 'brasa'), Learn(14, 'lanca'),
        Learn(20, 'mordida'), Learn(24, 'impulso'), Learn(28, 'agilidade'),
      ],
    ),
    'gotinha': Species(
      id: 'gotinha', name: 'Gotinha', type: ElementType.water,
      hp: 44, atk: 48, def: 65, spd: 43, xpYield: 63,
      growth: Growth.slow,
      evolvesTo: 'marezao', evolveLevel: 12,
      learnset: [
        Learn(1, 'investida'), Learn(1, 'jato'), Learn(7, 'rabada'),
        Learn(11, 'mordida'), Learn(14, 'congelar'), Learn(18, 'hidro'),
        Learn(22, 'encolher'),
      ],
    ),
    'marezao': Species(
      id: 'marezao', name: 'Marezão', type: ElementType.water,
      hp: 59, atk: 63, def: 80, spd: 58, xpYield: 142,
      growth: Growth.slow,
      learnset: [
        Learn(1, 'investida'), Learn(1, 'jato'), Learn(14, 'hidro'),
        Learn(20, 'mordida'), Learn(24, 'congelar'), Learn(28, 'encolher'),
      ],
    ),
    'folhinha': Species(
      id: 'folhinha', name: 'Folhinha', type: ElementType.grass,
      hp: 45, atk: 49, def: 49, spd: 45, xpYield: 64,
      growth: Growth.fast,
      evolvesTo: 'florestao', evolveLevel: 12,
      learnset: [
        Learn(1, 'investida'), Learn(1, 'vinha'), Learn(7, 'folha'),
        Learn(11, 'rabada'), Learn(14, 'absorver'), Learn(18, 'veneno'),
        Learn(22, 'grito'),
      ],
    ),
    'florestao': Species(
      id: 'florestao', name: 'Florestão', type: ElementType.grass,
      hp: 60, atk: 62, def: 63, spd: 60, xpYield: 141,
      growth: Growth.fast,
      learnset: [
        Learn(1, 'investida'), Learn(1, 'vinha'), Learn(14, 'folha'),
        Learn(20, 'absorver'), Learn(24, 'veneno'), Learn(28, 'grito'),
      ],
    ),
  };

  static const items = <String, Item>{
    'potion': Item('potion', 'Poção', 'Restaura 20 HP.'),
    'superpotion': Item('superpotion', 'Super Poção', 'Restaura 50 HP.'),
    'ball': Item('ball', 'Esfera', 'Captura criaturas selvagens.'),
    'fire_stone': Item('fire_stone', 'Pedra do Fogo', 'Evolui certas criaturas.'),
    'water_stone': Item('water_stone', 'Pedra da Água', 'Evolui certas criaturas.'),
    'leaf_stone': Item('leaf_stone', 'Pedra da Folha', 'Evolui certas criaturas.'),
  };

  static const starters = ['brasito', 'gotinha', 'folhinha'];

  /// Espécie que o rival escolhe: a que perde para o inicial do jogador.
  static String rivalPickFor(String starter) => switch (starter) {
        'brasito' => 'folhinha', // fogo > planta
        'gotinha' => 'brasito', // água > fogo
        _ => 'gotinha', // planta > água
      };

  /// Curva de experiência: experiência total necessária para o nível.
  static int xpForLevel(int level, [Growth growth = Growth.medium]) {
    final n = level * level * level;
    return switch (growth) {
      Growth.fast => (n * 4) ~/ 5,
      Growth.medium => n,
      Growth.slow => (n * 5) ~/ 4,
    };
  }
}
