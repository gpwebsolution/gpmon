/// Doce Raro: sobe um nível fora da batalha, ensinando golpes e evoluindo.
library;

import 'data.dart';
import 'evolution_logic.dart';
import 'models.dart';

// Resultado possível ao usar um Doce Raro.
enum RareCandyStatus { raised, maxed }

class RareCandyResult {
  final RareCandyStatus status;
  final String message;
  const RareCandyResult(this.status, this.message);

  bool get raised => status == RareCandyStatus.raised;
}

// Regras de subida de nível fora de batalha.
class RareCandyLogic {
  // Sobe um nível, aprende golpes e pode evoluir.
  static RareCandyResult apply(Creature creature) {
    if (creature.level >= 100) {
      return RareCandyResult(
          RareCandyStatus.maxed, '${creature.name} já está no nível máximo.');
    }
    final oldMax = creature.maxHp;
    creature.level++;
    creature.hp += creature.maxHp - oldMax;
    final parts = <String>[
      '${creature.name} subiu para o nível ${creature.level}!',
    ];
    // Mesmo caminho de aprendizado usado pela evolução por pedra/nível.
    parts.addAll(EvolutionLogic.apply(creature, creature.speciesId));

    final species = creature.species;
    final evo = species.evolvesTo;
    if (evo != null &&
        species.evoMethod == EvoMethod.level &&
        creature.level >= species.evolveLevel) {
      final before = creature.name;
      parts.add('O que? $before está evoluindo!');
      parts.addAll(EvolutionLogic.apply(creature, evo));
      parts.add('$before evoluiu para ${creature.name}!');
    }
    return RareCandyResult(RareCandyStatus.raised, parts.join(' '));
  }
}
