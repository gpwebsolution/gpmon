/// Regras puras do PC de armazenamento (sem widgets), testáveis isoladamente.
library;

import 'data.dart';
import 'models.dart';
import 'party_rules.dart';

// Resposta de uma ação do PC com sucesso e mensagem.
class PcResult {
  final bool ok;
  final String message;
  const PcResult(this.ok, this.message);

  const PcResult.ok(this.message) : ok = true;
  const PcResult.fail(this.message) : ok = false;
}

// Controla guardar, retirar e soltar Pokémon nas caixas.
class PcLogic {
  PcLogic(this.state);

  final GameState state;

  int get boxCount => GameState.boxCount;
  int get boxSize => GameState.boxSize;
  List<Creature> get currentBox => state.boxes[state.currentBox];
  int get currentBoxNumber => state.currentBox + 1;

  /// O depósito não pode deixar o time sem nenhuma criatura apta.
  bool canDeposit(int teamIndex) => PartyRules.canDeposit(state, teamIndex);

  /// Procura uma caixa com espaço a partir da atual (giro de 1..12).
  int? nextBoxWithSpace({int? from}) {
    final start = from ?? state.currentBox;
    for (var i = 0; i < boxCount; i++) {
      final idx = (start + i) % boxCount;
      if (state.boxes[idx].length < boxSize) return idx;
    }
    return null;
  }

  // Move um Pokémon da equipe para a primeira caixa com espaço.
  PcResult deposit(int teamIndex) {
    if (teamIndex < 0 || teamIndex >= state.team.length) {
      return PcResult.fail(_s('pc_no_creature', 'Escolha um POKéMON.'));
    }
    if (state.team.length <= 1) {
      return PcResult.fail(
          _s('pc_last_creature', 'Você precisa de ao menos um POKéMON!'));
    }
    final c = state.team[teamIndex];
    if (!canDeposit(teamIndex)) {
      return PcResult.fail(_s(
          'pc_last_healthy', 'Você precisa de ao menos um POKéMON saudável!'));
    }
    final target = nextBoxWithSpace();
    if (target == null) {
      return PcResult.fail(
          _s('pc_boxes_full', 'Todas as caixas estão cheias!'));
    }
    state.team.removeAt(teamIndex);
    state.boxes[target].add(c);
    state.currentBox = target;
    return PcResult.ok('${c.name} foi guardado na caixa ${target + 1}.');
  }

  // Tira um Pokémon da caixa e coloca na equipe.
  PcResult withdraw(int creatureIndex, {int? boxIndex}) {
    if (state.team.length >= 6) {
      return PcResult.fail(_s('pc_team_full', 'Sua equipe já tem 6 POKéMON!'));
    }
    final idx = boxIndex ?? state.currentBox;
    if (idx < 0 || idx >= boxCount) {
      return PcResult.fail(_s('pc_no_box', 'Caixa inválida.'));
    }
    final box = state.boxes[idx];
    if (creatureIndex < 0 || creatureIndex >= box.length) {
      return PcResult.fail(_s('pc_no_creature', 'Escolha um POKéMON.'));
    }
    final c = box.removeAt(creatureIndex);
    state.team.add(c);
    state.registerCaught(c.speciesId);
    return PcResult.ok('${c.name} entrou para a equipe!');
  }

  /// Solta uma criatura da caixa. A confirmação dupla fica na UI.
  PcResult release(int creatureIndex, {int? boxIndex}) {
    final idx = boxIndex ?? state.currentBox;
    if (idx < 0 || idx >= boxCount) {
      return PcResult.fail(_s('pc_no_box', 'Caixa inválida.'));
    }
    final box = state.boxes[idx];
    if (creatureIndex < 0 || creatureIndex >= box.length) {
      return PcResult.fail(_s('pc_no_creature', 'Escolha um POKéMON.'));
    }
    final c = box.removeAt(creatureIndex);
    return PcResult.ok('${c.name} foi solto. Adeus!');
  }

  /// Troca de caixa em giro 1..12.
  PcResult switchBox(int delta) {
    final next = (state.currentBox + delta) % boxCount;
    state.currentBox = (next + boxCount) % boxCount;
    return PcResult.ok('Caixa ${state.currentBox + 1} de $boxCount.');
  }

  bool get hasAnyBoxItem => state.boxes.any((b) => b.isNotEmpty);

  int get totalStored => state.boxes.fold(0, (sum, b) => sum + b.length);

  String _s(String key, String fallback) => Data.string(key, fallback);
}
