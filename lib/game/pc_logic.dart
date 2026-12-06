/// Regras puras do PC de armazenamento (sem widgets), testáveis isoladamente.
library;

import 'dart:math';

import 'data.dart';
import 'models.dart';

class PcResult {
  final bool ok;
  final String message;
  const PcResult(this.ok, this.message);

  const PcResult.ok(this.message) : ok = true;
  const PcResult.fail(this.message) : ok = false;
}

class PcLogic {
  PcLogic(this.state);

  final GameState state;

  int get boxCount => GameState.boxCount;
  int get boxSize => GameState.boxSize;
  List<Creature> get currentBox => state.boxes[state.currentBox];
  int get currentBoxNumber => state.currentBox + 1;

  int get healthyCount => state.team.where((c) => !c.fainted).length;

  /// A última criatura saudável não pode ser depositada.
  bool canDeposit(int teamIndex) {
    if (teamIndex < 0 || teamIndex >= state.team.length) return false;
    if (state.team.length <= 1) return false;
    final c = state.team[teamIndex];
    if (!c.fainted && healthyCount <= 1) return false;
    return true;
  }

  bool canWithdraw() => state.team.length < 6;

  /// Procura uma caixa com espaço a partir da atual (giro de 1..12).
  int? nextBoxWithSpace({int? from}) {
    final start = from ?? state.currentBox;
    for (var i = 0; i < boxCount; i++) {
      final idx = (start + i) % boxCount;
      if (state.boxes[idx].length < boxSize) return idx;
    }
    return null;
  }

  PcResult deposit(int teamIndex) {
    if (teamIndex < 0 || teamIndex >= state.team.length) {
      return PcResult.fail(_s('pc_no_creature', 'Escolha uma criatura.'));
    }
    if (state.team.length <= 1) {
      return PcResult.fail(
          _s('pc_last_creature', 'Você precisa de ao menos uma criatura!'));
    }
    final c = state.team[teamIndex];
    if (!c.fainted && healthyCount <= 1) {
      return PcResult.fail(_s('pc_last_healthy',
          'Você precisa de ao menos uma criatura saudável!'));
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

  PcResult withdraw(int creatureIndex, {int? boxIndex}) {
    if (state.team.length >= 6) {
      return PcResult.fail(
          _s('pc_team_full', 'Sua equipe já tem 6 criaturas!'));
    }
    final idx = boxIndex ?? state.currentBox;
    if (idx < 0 || idx >= boxCount) {
      return PcResult.fail(_s('pc_no_box', 'Caixa inválida.'));
    }
    final box = state.boxes[idx];
    if (creatureIndex < 0 || creatureIndex >= box.length) {
      return PcResult.fail(_s('pc_no_creature', 'Escolha uma criatura.'));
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
      return PcResult.fail(_s('pc_no_creature', 'Escolha uma criatura.'));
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

  PcResult moveToBox(int boxIndex) {
    if (boxIndex < 0 || boxIndex >= boxCount) {
      return PcResult.fail(_s('pc_no_box', 'Caixa inválida.'));
    }
    state.currentBox = boxIndex;
    return PcResult.ok('Caixa ${state.currentBox + 1} de $boxCount.');
  }

  bool get hasAnyBoxItem => state.boxes.any((b) => b.isNotEmpty);

  int get totalStored => state.boxes.fold(0, (sum, b) => sum + b.length);

  int get firstNonEmptyBox {
    for (var i = 0; i < boxCount; i++) {
      if (state.boxes[i].isNotEmpty) return i;
    }
    return 0;
  }

  static int clampIndex(int value, int length) =>
      length == 0 ? 0 : min(max(0, value), length - 1);

  String _s(String key, String fallback) => Data.string(key, fallback);
}
