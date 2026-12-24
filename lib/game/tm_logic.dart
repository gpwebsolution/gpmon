/// Ensino de golpes por Máquina Técnica (TM).
library;

import 'data.dart';
import 'models.dart';

// Resultados possíveis ao ensinar um golpe por TM.
enum TmTeachStatus {
  taught,
  replaced,
  alreadyKnown,
  needsSlot,
  incompatible,
  invalid,
}

// Mensagem e status devolvidos após tentar ensinar.
class TmTeachResult {
  final TmTeachStatus status;
  final String message;
  final String? moveId;
  const TmTeachResult(this.status, this.message, [this.moveId]);

  bool get learned =>
      status == TmTeachStatus.taught || status == TmTeachStatus.replaced;
}

/// Regras puras de aprendizado: sem itens, save ou UI.
class TmLogic {
  static TmTeachResult teach(
    Creature creature,
    String moveId, {
    int? replaceSlot,
  }) {
    // Verifica se o golpe existe antes de ensinar.
    final move = Data.moves[moveId];
    if (move == null) {
      return const TmTeachResult(TmTeachStatus.invalid, 'Golpe desconhecido.');
    }
    final allowed = Data.species[creature.speciesId]?.tmhm;
    if (allowed != null && !allowed.contains(moveId)) {
      return TmTeachResult(TmTeachStatus.incompatible,
          '${creature.name} não pode aprender ${move.name}.', moveId);
    }
    if (creature.moves.any((slot) => slot.id == moveId)) {
      return TmTeachResult(TmTeachStatus.alreadyKnown,
          '${creature.name} já conhece ${move.name}.', moveId);
    }
    if (creature.moves.length < 4) {
      creature.moves.add(MoveSlot(moveId, move.pp));
      return TmTeachResult(TmTeachStatus.taught,
          '${creature.name} aprendeu ${move.name}!', moveId);
    }
    if (replaceSlot == null ||
        replaceSlot < 0 ||
        replaceSlot >= creature.moves.length) {
      return TmTeachResult(
          TmTeachStatus.needsSlot, 'Escolha um golpe para esquecer.', moveId);
    }
    final old = creature.moves[replaceSlot];
    creature.moves[replaceSlot] = MoveSlot(moveId, move.pp);
    return TmTeachResult(
        TmTeachStatus.replaced,
        '${creature.name} esqueceu ${old.move.name} e aprendeu ${move.name}!',
        moveId);
  }
}
