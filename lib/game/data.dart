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
  const Move(this.id, this.name, this.type, this.power, this.accuracy, this.pp);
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
    'brasa': Move('brasa', 'Brasa', ElementType.fire, 40, 100, 25),
    'lanca': Move('lanca', 'Lança-Chamas', ElementType.fire, 70, 90, 10),
    'jato': Move('jato', 'Jato Dágua', ElementType.water, 40, 100, 25),
    'hidro': Move('hidro', 'Hidropulso', ElementType.water, 65, 90, 10),
    'vinha': Move('vinha', 'Chicote de Vinha', ElementType.grass, 45, 100, 25),
    'folha': Move('folha', 'Folha Navalha', ElementType.grass, 55, 95, 20),
  };

  /// Golpe usado quando todos os PP acabam.
  static const struggle =
      Move('struggle', 'Esforço', ElementType.normal, 35, 100, 1);

  static const species = <String, Species>{
    'brasito': Species(
      id: 'brasito', name: 'Brasito', type: ElementType.fire,
      hp: 39, atk: 52, def: 43, spd: 65, xpYield: 62,
      evolvesTo: 'chamarao', evolveLevel: 12,
      learnset: [Learn(1, 'investida'), Learn(1, 'brasa'), Learn(6, 'rabada'), Learn(10, 'mordida')],
    ),
    'chamarao': Species(
      id: 'chamarao', name: 'Chamarão', type: ElementType.fire,
      hp: 58, atk: 64, def: 58, spd: 80, xpYield: 142,
      learnset: [Learn(1, 'investida'), Learn(1, 'brasa'), Learn(14, 'lanca'), Learn(20, 'mordida')],
    ),
    'gotinha': Species(
      id: 'gotinha', name: 'Gotinha', type: ElementType.water,
      hp: 44, atk: 48, def: 65, spd: 43, xpYield: 63,
      evolvesTo: 'marezao', evolveLevel: 12,
      learnset: [Learn(1, 'investida'), Learn(1, 'jato'), Learn(7, 'rabada'), Learn(11, 'mordida')],
    ),
    'marezao': Species(
      id: 'marezao', name: 'Marezão', type: ElementType.water,
      hp: 59, atk: 63, def: 80, spd: 58, xpYield: 142,
      learnset: [Learn(1, 'investida'), Learn(1, 'jato'), Learn(14, 'hidro'), Learn(20, 'mordida')],
    ),
    'folhinha': Species(
      id: 'folhinha', name: 'Folhinha', type: ElementType.grass,
      hp: 45, atk: 49, def: 49, spd: 45, xpYield: 64,
      evolvesTo: 'florestao', evolveLevel: 12,
      learnset: [Learn(1, 'investida'), Learn(1, 'vinha'), Learn(7, 'folha'), Learn(11, 'rabada')],
    ),
    'florestao': Species(
      id: 'florestao', name: 'Florestão', type: ElementType.grass,
      hp: 60, atk: 62, def: 63, spd: 60, xpYield: 141,
      learnset: [Learn(1, 'investida'), Learn(1, 'vinha'), Learn(14, 'folha'), Learn(20, 'mordida')],
    ),
  };

  static const items = <String, Item>{
    'potion': Item('potion', 'Poção', 'Restaura 20 HP.'),
    'ball': Item('ball', 'Esfera', 'Captura criaturas selvagens.'),
  };

  static const starters = ['brasito', 'gotinha', 'folhinha'];

  /// Espécie que o rival escolhe: a que perde para o inicial do jogador.
  static String rivalPickFor(String starter) => switch (starter) {
        'brasito' => 'folhinha', // fogo > planta
        'gotinha' => 'brasito', // água > fogo
        _ => 'gotinha', // planta > água
      };

  static int xpForLevel(int level) => level * level * level;
}
