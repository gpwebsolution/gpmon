/// Uso de PP Up: aumenta o PP máximo de um golpe até três vezes.
library;

import 'models.dart';

// Resultados possíveis ao tentar aplicar um PP Up.
enum PpUpStatus { raised, maxed, invalid }

// Mensagem e status devolvidos após aplicar o PP Up.
class PpUpResult {
  final PpUpStatus status;
  final String message;
  const PpUpResult(this.status, this.message);

  bool get raised => status == PpUpStatus.raised;
}

class PpUpLogic {
  // Aplica o item no golpe escolhido e relata o resultado.
  static PpUpResult apply(Creature creature, int slotIndex) {
    if (slotIndex < 0 || slotIndex >= creature.moves.length) {
      return const PpUpResult(PpUpStatus.invalid, 'Escolha um golpe.');
    }
    final slot = creature.moves[slotIndex];
    if (!slot.canPpUp) {
      return PpUpResult(
          PpUpStatus.maxed, 'O PP de ${slot.move.name} já está no máximo!');
    }
    slot.applyPpUp();
    return PpUpResult(PpUpStatus.raised,
        'O PP de ${slot.move.name} subiu para ${slot.maxPp}!');
  }

  /// Um PP Up só pode ser usado se algum golpe ainda aceita o aumento.
  static bool anyAvailable(Creature creature) =>
      creature.moves.any((m) => m.canPpUp);
}
