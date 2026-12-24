/// Evolução por pedra fora da batalha (mochila).
library;

import 'data.dart';
import 'models.dart';

// Diz se a evolução ocorreu e qual mensagem mostrar.
class StoneEvolutionResult {
  final bool evolved;
  final String message;
  const StoneEvolutionResult(this.evolved, this.message);
}

// Regras de evolução fora da batalha.
class EvolutionLogic {
  /// Aplica um item de evolução em [c] (pedra ou Cabo Link, D15).
  ///
  /// O chamador consome a pedra apenas quando [StoneEvolutionResult.evolved];
  /// o Cabo Link é item-chave reutilizável e não é consumido.
  static StoneEvolutionResult useStone(Creature c, String itemId) {
    final item = Data.items[itemId];
    if (item == null || (!item.isStone && !item.isLinkCable)) {
      return const StoneEvolutionResult(false, 'Este item não evolui POKéMON.');
    }
    final evo = item.isLinkCable
        ? c.species.tradeEvolution
        : c.species.stoneEvolutionFor(itemId);
    if (evo == null) {
      return StoneEvolutionResult(
          false, '${c.name} não reagiu a ${item.name}.');
    }
    final before = c.name;
    final learned = apply(c, evo.to);
    final parts = <String>[
      'O que? $before está evoluindo!',
      '$before evoluiu para ${c.name}!',
      ...learned,
    ];
    return StoneEvolutionResult(true, parts.join(' '));
  }

  /// Troca a espécie preservando a fração de HP e aprendendo os golpes do
  /// nível atual. Devolve as mensagens de aprendizado (para a UI).
  static List<String> apply(Creature c, String speciesId) {
    final oldMax = c.maxHp;
    c.speciesId = speciesId;
    c.hp += c.maxHp - oldMax;
    return _learnLevelMoves(c);
  }

  static List<String> _learnLevelMoves(Creature c) {
    final out = <String>[];
    for (final learn in c.species.learnset) {
      if (learn.level != c.level) continue;
      if (c.moves.any((m) => m.id == learn.move)) continue;
      final move = Data.moves[learn.move];
      if (move == null) continue;
      // Se não houver espaço, troca o golpe mais fraco.
      if (c.moves.length < 4) {
        c.moves.add(MoveSlot(move.id, move.pp));
        out.add('${c.name} aprendeu ${move.name}!');
        continue;
      }
      final old = c.moves.removeAt(_weakest(c));
      c.moves.add(MoveSlot(move.id, move.pp));
      out.add('${c.name} esqueceu ${old.move.name} e aprendeu ${move.name}!');
    }
    return out;
  }

  static int _weakest(Creature c) {
    var worst = 0;
    var worstScore = double.infinity;
    for (var i = 0; i < c.moves.length; i++) {
      final mv = c.moves[i].move;
      final score = mv.power +
          (mv.inflicts != null ? 25 : 0) +
          (mv.stat != null ? 15 : 0);
      if (score < worstScore) {
        worstScore = score.toDouble();
        worst = i;
      }
    }
    return worst;
  }
}
