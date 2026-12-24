/// IA de treinador da Gen 1.
///
/// Fontes:
/// - `engine/battle/trainer_ai.asm` (`AIEnemyTrainerChooseMoves`,
///   `AIMoveChoiceModification1..4`, rotinas por classe).
/// - `data/trainers/move_choices.asm` e `data/trainers/ai_pointers.asm`
///   (embutidos em `assets/data/gen1/trainers.json` pelo gerador).
/// - `engine/battle/core.asm` (`AIGetTypeEffectiveness`).
///
/// A escolha de golpe acontece **todo turno**; as rotinas por classe decidem
/// apenas item/troca e consomem `ai.uses` quando usam item.
library;

import 'rng.dart';
import 'status_gen1.dart';
import 'type_chart.dart';

/// Dados mínimos de um golpe para a IA. Use `null` em slots vazios.
class AiMove {
  const AiMove({
    required this.key,
    required this.effectId,
    required this.power,
    required this.type,
  });

  final String key;
  final int effectId;
  final int power;
  final PokemonType type;
}

/// Rotinas de `data/trainers/ai_pointers.asm`.
// Cada treinador importante tem uma rotina própria de decisão.
enum AiRoutine {
  generic,
  juggler,
  blackbelt,
  giovanni,
  cooltrainerM,
  cooltrainerF,
  brock,
  misty,
  ltSurge,
  erika,
  koga,
  blaine,
  sabrina,
  rival2,
  rival3,
  lorelei,
  bruno,
  agatha,
  lance;

  static AiRoutine fromAsm(String name) {
    switch (name) {
      case 'GenericAI':
        return generic;
      case 'JugglerAI':
        return juggler;
      case 'BlackbeltAI':
        return blackbelt;
      case 'GiovanniAI':
        return giovanni;
      case 'CooltrainerMAI':
        return cooltrainerM;
      case 'CooltrainerFAI':
        return cooltrainerF;
      case 'BrockAI':
        return brock;
      case 'MistyAI':
        return misty;
      case 'LtSurgeAI':
        return ltSurge;
      case 'ErikaAI':
        return erika;
      case 'KogaAI':
        return koga;
      case 'BlaineAI':
        return blaine;
      case 'SabrinaAI':
        return sabrina;
      case 'Rival2AI':
        return rival2;
      case 'Rival3AI':
        return rival3;
      case 'LoreleiAI':
        return lorelei;
      case 'BrunoAI':
        return bruno;
      case 'AgathaAI':
        return agatha;
      case 'LanceAI':
        return lance;
      default:
        throw ArgumentError.value(name, 'name', 'rotina de IA desconhecida');
    }
  }
}

enum AiItem {
  potion,
  superPotion,
  hyperPotion,
  fullHeal,
  fullRestore,
  xAttack,
  xDefend,
  xSpeed,
  guardSpec,
}

// Ação da IA: usar item, trocar de Pokémon ou não fazer nada.
class AiAction {
  const AiAction.none()
      : item = null,
        switchMon = false;

  const AiAction.item(this.item) : switchMon = false;

  const AiAction.switchMon()
      : item = null,
        switchMon = true;

  final AiItem? item;
  final bool switchMon;

  // Indica se a IA realmente fará algo neste turno.
  bool get acts => item != null || switchMon;
}

class TrainerAiGen1 {
  const TrainerAiGen1._();

  // Converte porcentagem para a escala 0..255 usada pelo Red.
  static int _pct(int percent) => percent * 255 ~/ 100;
  static int _pctPlusOne(int percent) => _pct(percent) + 1;

  /// Efeitos que a modificação 1 desencoraja quando o alvo já tem status.
  // IDs de efeitos de status que evitam repetir status no alvo.
  static const _statusAilmentEffects = {0x01, 0x20, 0x42, 0x43};

  static bool _isPreferredByModification2(int effectId) =>
      (effectId >= 0x0A && effectId < 0x1A) ||
      (effectId >= 0x32 && effectId < 0x42);

  static bool _isAlwaysBetterEffect(int effectId) =>
      effectId == 0x28 || effectId == 0x29 || effectId == 0x2B;

  /// Reproduz `AIEnemyTrainerChooseMoves` + modificações da classe.
  ///
  /// Retorna o índice (0..3) do golpe escolhido, ou `null` se não houver golpe.
  /// [disabledSlot] é o índice do golpe desabilitado (peso 0x50 = 80).
  static int? chooseMoveIndex({
    required List<AiMove?> moves,
    int? disabledSlot,
    required StatusCondition playerStatus,
    required int aiLayer2Encouragement,
    required List<PokemonType> defenderTypes,
    required List<int> moveChoiceMods,
    required GameRng rng,
  }) {
    if (moves.length != 4) {
      throw ArgumentError.value(moves.length, 'moves', 'a Gen 1 tem 4 slots');
    }
    // Todos os golpes começam com peso 10 (escolha padrão).
    final weights = List<int>.filled(4, 10);
    if (disabledSlot != null) {
      if (disabledSlot < 0 || disabledSlot >= 4) {
        throw RangeError.range(disabledSlot, 0, 3, 'disabledSlot');
      }
      // Golpe desabilitado recebe peso 0x50 (80) no Red.
      weights[disabledSlot] = 0x50;
    }

    for (final mod in moveChoiceMods) {
      switch (mod) {
        case 1:
          _modification1(moves, weights, playerStatus);
        case 2:
          _modification2(moves, weights, aiLayer2Encouragement);
        case 3:
          _modification3(moves, weights, defenderTypes);
        case 4:
          break;
        default:
          throw ArgumentError.value(mod, 'moveChoiceMods', 'mod 1..4');
      }
    }

    // Menor peso vence; empate será decidido por sorteio.
    int? minWeight;
    for (var i = 0; i < 4; i++) {
      if (moves[i] == null) continue;
      if (minWeight == null || weights[i] < minWeight) minWeight = weights[i];
    }
    if (minWeight == null) return null;

    final candidates = <int>[
      for (var i = 0; i < 4; i++)
        if (moves[i] != null && weights[i] == minWeight) i,
    ];
    if (candidates.length == 1) return candidates.first;
    return candidates[rng.nextInt(candidates.length)];
  }

  // Modificação 1 penaliza status quando o alvo já tem um.
  static void _modification1(
    List<AiMove?> moves,
    List<int> weights,
    StatusCondition playerStatus,
  ) {
    if (playerStatus == StatusCondition.none) return;
    for (var i = 0; i < 4; i++) {
      final move = moves[i];
      if (move == null) break;
      if (move.power == 0 && _statusAilmentEffects.contains(move.effectId)) {
        weights[i] += 5;
      }
    }
  }

  // Camada 2 incentiva certos efeitos reduzindo o peso deles.
  static void _modification2(
    List<AiMove?> moves,
    List<int> weights,
    int aiLayer2Encouragement,
  ) {
    if (aiLayer2Encouragement != 1) return;
    for (var i = 0; i < 4; i++) {
      final move = moves[i];
      if (move == null) break;
      if (_isPreferredByModification2(move.effectId)) weights[i] -= 1;
    }
  }

  // Modificação 3 olha efetividade: golpe muito bom baixa o peso.
  static void _modification3(
    List<AiMove?> moves,
    List<int> weights,
    List<PokemonType> defenderTypes,
  ) {
    for (var i = 0; i < 4; i++) {
      final move = moves[i];
      if (move == null) break;
      final effectiveness = TypeChart.aiFactor(move.type, defenderTypes);
      if (effectiveness == 16) continue;
      if (effectiveness > 16) {
        weights[i] -= 1;
        continue;
      }
      if (_hasBetterMove(moves, move)) weights[i] += 1;
    }
  }

  static bool _hasBetterMove(List<AiMove?> moves, AiMove current) {
    for (var i = 0; i < 4; i++) {
      final other = moves[i];
      if (other == null) break;
      if (_isAlwaysBetterEffect(other.effectId)) return true;
      if (other.type == current.type) continue;
      if (other.power > 0) return true;
    }
    return false;
  }

  /// Executa a rotina da classe. [roll] é o byte de `BattleRandom` (0..255).
  static AiAction chooseAction({
    required AiRoutine routine,
    required int roll,
    required int currentHp,
    required int maxHp,
    required bool hasStatus,
    required int healthyPartyCount,
  }) {
    if (roll < 0 || roll > 255) {
      throw RangeError.range(roll, 0, 255, 'roll');
    }
    final low = _HpFraction(currentHp, maxHp);
    // Só troca se houver pelo menos dois Pokémon saudáveis.
    AiAction maybeSwitch() => healthyPartyCount >= 2
        ? const AiAction.switchMon()
        : const AiAction.none();

    switch (routine) {
      case AiRoutine.generic:
        return const AiAction.none();
      case AiRoutine.juggler:
        return roll < _pctPlusOne(25) ? maybeSwitch() : const AiAction.none();
      case AiRoutine.blackbelt:
        return roll < _pct(13) - 1
            ? const AiAction.item(AiItem.xAttack)
            : const AiAction.none();
      case AiRoutine.giovanni:
        return roll < _pctPlusOne(25)
            ? const AiAction.item(AiItem.guardSpec)
            : const AiAction.none();
      case AiRoutine.cooltrainerM:
        return roll < _pctPlusOne(25)
            ? const AiAction.item(AiItem.xAttack)
            : const AiAction.none();
      case AiRoutine.cooltrainerF:
        if (low.below(10)) return const AiAction.item(AiItem.hyperPotion);
        if (low.below(5)) return maybeSwitch();
        return const AiAction.none();
      case AiRoutine.brock:
        return hasStatus
            ? const AiAction.item(AiItem.fullHeal)
            : const AiAction.none();
      case AiRoutine.misty:
        return roll < _pctPlusOne(25)
            ? const AiAction.item(AiItem.xDefend)
            : const AiAction.none();
      case AiRoutine.ltSurge:
        return roll < _pctPlusOne(25)
            ? const AiAction.item(AiItem.xSpeed)
            : const AiAction.none();
      case AiRoutine.erika:
        return roll < _pctPlusOne(50) && low.below(10)
            ? const AiAction.item(AiItem.superPotion)
            : const AiAction.none();
      case AiRoutine.koga:
        return roll < _pctPlusOne(25)
            ? const AiAction.item(AiItem.xAttack)
            : const AiAction.none();
      case AiRoutine.blaine:
        return roll < _pctPlusOne(25)
            ? const AiAction.item(AiItem.superPotion)
            : const AiAction.none();
      case AiRoutine.sabrina:
        return roll < _pctPlusOne(25) && low.below(10)
            ? const AiAction.item(AiItem.hyperPotion)
            : const AiAction.none();
      case AiRoutine.rival2:
        return roll < _pct(13) - 1 && low.below(5)
            ? const AiAction.item(AiItem.potion)
            : const AiAction.none();
      case AiRoutine.rival3:
        return roll < _pct(13) - 1 && low.below(5)
            ? const AiAction.item(AiItem.fullRestore)
            : const AiAction.none();
      case AiRoutine.lorelei:
        return roll < _pctPlusOne(50) && low.below(5)
            ? const AiAction.item(AiItem.superPotion)
            : const AiAction.none();
      case AiRoutine.bruno:
        return roll < _pctPlusOne(25)
            ? const AiAction.item(AiItem.xDefend)
            : const AiAction.none();
      case AiRoutine.agatha:
        if (roll < _pct(8)) return maybeSwitch();
        if (roll >= _pctPlusOne(50)) return const AiAction.none();
        return low.below(4)
            ? const AiAction.item(AiItem.superPotion)
            : const AiAction.none();
      case AiRoutine.lance:
        return roll < _pctPlusOne(50) && low.below(5)
            ? const AiAction.item(AiItem.hyperPotion)
            : const AiAction.none();
    }
  }
}

class _HpFraction {
  const _HpFraction(this.current, this.max);

  final int current;
  final int max;

  bool below(int divisor) => current < max ~/ divisor;
}
