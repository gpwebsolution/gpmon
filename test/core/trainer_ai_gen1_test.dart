import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/rng.dart';
import 'package:gpmon/core/status_gen1.dart';
import 'package:gpmon/core/trainer_ai_gen1.dart';
import 'package:gpmon/core/type_chart.dart';

Map<String, dynamic> _load(String name) =>
    jsonDecode(File('assets/data/gen1/$name').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  final movesDoc = _load('moves.json');
  final trainersDoc = _load('trainers.json');
  final moves = (movesDoc['moves'] as List).cast<Map<String, dynamic>>();
  final classes = (trainersDoc['classes'] as List).cast<Map<String, dynamic>>();

  AiMove move(String key) {
    final data = moves.firstWhere((m) => m['key'] == key);
    return AiMove(
      key: key,
      effectId: data['effectId'] as int,
      power: data['power'] as int,
      type: PokemonType.values.byName(
        (data['type'] as String).toLowerCase(),
      ),
    );
  }

  group('dados de IA do pokered', () {
    test('47 classes têm rotina e modificações válidas', () {
      expect(classes, hasLength(47));
      for (final c in classes) {
        final routine = AiRoutine.fromAsm(
          (c['ai'] as Map<String, dynamic>)['routine'] as String,
        );
        expect(routine, isNotNull, reason: c['key'] as String);
        final uses = (c['ai'] as Map<String, dynamic>)['uses'] as int;
        expect(uses, inInclusiveRange(1, 5), reason: c['key'] as String);
        final mods = (c['moveChoiceMods'] as List).cast<int>();
        expect(mods.toSet(), hasLength(mods.length),
            reason: c['key'] as String);
        for (final mod in mods) {
          expect(mod, inInclusiveRange(1, 4), reason: c['key'] as String);
        }
      }
    });

    test('effectId bate com as constantes do pokered', () {
      int id(String key) =>
          moves.firstWhere((m) => m['key'] == key)['effectId'] as int;
      expect(id('POUND'), 0x00);
      expect(id('THUNDERBOLT'), 0x06);
      expect(id('GROWL'), 0x12);
      expect(id('SWORDS_DANCE'), 0x32);
      expect(id('SUPER_FANG'), 0x28);
      expect(id('TRANSFORM'), 0x39);
    });
  });

  group('efetividade de tipo da IA', () {
    test('neutro é 16 (bug do Red) e super é 20', () {
      expect(TypeChart.aiFactor(PokemonType.normal, [PokemonType.normal]), 16);
      expect(TypeChart.aiFactor(PokemonType.water, [PokemonType.fire]), 20);
      expect(TypeChart.aiFactor(PokemonType.electric, [PokemonType.ground]), 0);
    });

    test('usa só o primeiro par da tabela, sem multiplicar', () {
      expect(
        TypeChart.aiFactor(
          PokemonType.ice,
          [PokemonType.water, PokemonType.flying],
        ),
        5,
      );
    });
  });

  group('escolha de golpe', () {
    int? pick({
      required List<AiMove?> moves,
      required String trainerClass,
      StatusCondition playerStatus = StatusCondition.none,
      int aiLayer2 = 0,
      List<PokemonType> defender = const [PokemonType.normal],
      int? disabledSlot,
      List<int> rng = const [],
    }) {
      final mods = ((classes.firstWhere(
        (c) => c['key'] == trainerClass,
      ))['moveChoiceMods'] as List)
          .cast<int>();
      return TrainerAiGen1.chooseMoveIndex(
        moves: moves,
        disabledSlot: disabledSlot,
        playerStatus: playerStatus,
        aiLayer2Encouragement: aiLayer2,
        defenderTypes: defender,
        moveChoiceMods: mods,
        rng: FixedGameRng(rng),
      );
    }

    test('sem modificações sortea entre os 4', () {
      final m = [move('TACKLE'), move('POUND'), move('GROWL'), move('EMBER')];
      expect(pick(moves: m, trainerClass: 'YOUNGSTER', rng: [0]), 0);
      expect(pick(moves: m, trainerClass: 'YOUNGSTER', rng: [2]), 2);
    });

    test('modificação 1 desencoraja status se o alvo já tem status', () {
      final m = [
        move('SLEEP_POWDER'),
        move('TACKLE'),
        move('GROWL'),
        move('POUND'),
      ];
      expect(
        pick(
          moves: m,
          trainerClass: 'BUG_CATCHER',
          playerStatus: StatusCondition.poison,
          rng: [0],
        ),
        1,
      );
      expect(
        pick(
          moves: m,
          trainerClass: 'BUG_CATCHER',
          playerStatus: StatusCondition.poison,
          rng: [2],
        ),
        3,
      );
    });

    test('modificação 2 prefere efeitos da faixa com layer 2', () {
      final m = [
        move('SWORDS_DANCE'),
        move('TACKLE'),
        move('EMBER'),
        move('POUND'),
      ];
      expect(
        pick(moves: m, trainerClass: 'SUPER_NERD', aiLayer2: 1),
        0,
      );
    });

    test('modificação 3 incentiva supereficaz e desencoraja fraco', () {
      final superEffective = [
        move('EMBER'),
        move('TACKLE'),
        move('GROWL'),
        move('POUND'),
      ];
      expect(
        pick(
          moves: superEffective,
          trainerClass: 'SAILOR',
          defender: const [PokemonType.grass],
        ),
        0,
      );

      final weak = [
        move('WATER_GUN'),
        move('TACKLE'),
        move('GROWL'),
        null,
      ];
      expect(
        pick(
          moves: weak,
          trainerClass: 'SAILOR',
          defender: const [PokemonType.grass],
          rng: [0],
        ),
        1,
      );
    });

    test('golpe desabilitado nunca é o mínimo', () {
      final m = [move('TACKLE'), move('POUND'), move('GROWL'), move('EMBER')];
      expect(
        pick(
          moves: m,
          trainerClass: 'YOUNGSTER',
          disabledSlot: 0,
          rng: [0],
        ),
        isNot(0),
      );
    });

    test('slots vazios são ignorados', () {
      final m = [move('TACKLE'), null, null, null];
      expect(
        pick(moves: m, trainerClass: 'YOUNGSTER'),
        0,
      );
      expect(
        pick(moves: const [null, null, null, null], trainerClass: 'YOUNGSTER'),
        isNull,
      );
    });
  });

  group('ações por classe', () {
    AiAction action(
      AiRoutine routine,
      int roll, {
      int hp = 100,
      int maxHp = 100,
      bool status = false,
      int healthy = 6,
    }) =>
        TrainerAiGen1.chooseAction(
          routine: routine,
          roll: roll,
          currentHp: hp,
          maxHp: maxHp,
          hasStatus: status,
          healthyPartyCount: healthy,
        );

    test('GenericAI nunca age e Juggler troca abaixo de 25%', () {
      expect(action(AiRoutine.generic, 0).acts, isFalse);
      expect(action(AiRoutine.juggler, 63).switchMon, isTrue);
      expect(action(AiRoutine.juggler, 64).acts, isFalse);
      expect(action(AiRoutine.juggler, 0, healthy: 1).acts, isFalse);
    });

    test('Blackbelt usa X Attack abaixo de 13%-1', () {
      expect(action(AiRoutine.blackbelt, 31).item, AiItem.xAttack);
      expect(action(AiRoutine.blackbelt, 32).acts, isFalse);
    });

    test('Giovanni usa Guard Spec a 25%', () {
      expect(action(AiRoutine.giovanni, 63).item, AiItem.guardSpec);
      expect(action(AiRoutine.giovanni, 64).acts, isFalse);
    });

    test(
        'CooltrainerF ignora o roll e cura abaixo de 1/10, troca abaixo de 1/5',
        () {
      expect(
        action(AiRoutine.cooltrainerF, 255, hp: 9).item,
        AiItem.hyperPotion,
      );
      expect(action(AiRoutine.cooltrainerF, 255, hp: 19).switchMon, isTrue);
      expect(action(AiRoutine.cooltrainerF, 0, hp: 20).acts, isFalse);
    });

    test('Brock cura status e Misty/LtSurge usam X item', () {
      expect(action(AiRoutine.brock, 0, status: true).item, AiItem.fullHeal);
      expect(action(AiRoutine.brock, 255, status: false).acts, isFalse);
      expect(action(AiRoutine.misty, 63).item, AiItem.xDefend);
      expect(action(AiRoutine.ltSurge, 63).item, AiItem.xSpeed);
    });

    test('Erika cura abaixo de 1/10 e Blaine usa Super Potion sempre', () {
      expect(
        action(AiRoutine.erika, 127, hp: 9).item,
        AiItem.superPotion,
      );
      expect(action(AiRoutine.erika, 127, hp: 10).acts, isFalse);
      expect(action(AiRoutine.erika, 128, hp: 9).acts, isFalse);
      expect(action(AiRoutine.blaine, 63, hp: 100).item, AiItem.superPotion);
      expect(action(AiRoutine.blaine, 64, hp: 100).acts, isFalse);
    });

    test('Sabrina, Lorelei e Lance dependem do HP', () {
      expect(
        action(AiRoutine.sabrina, 63, hp: 9).item,
        AiItem.hyperPotion,
      );
      expect(action(AiRoutine.sabrina, 63, hp: 10).acts, isFalse);
      expect(
        action(AiRoutine.lorelei, 127, hp: 19).item,
        AiItem.superPotion,
      );
      expect(action(AiRoutine.lorelei, 128, hp: 19).acts, isFalse);
      expect(
        action(AiRoutine.lance, 127, hp: 19).item,
        AiItem.hyperPotion,
      );
      expect(action(AiRoutine.lance, 127, hp: 20).acts, isFalse);
    });

    test('Rival 2/3 curam abaixo de 1/5', () {
      for (final pair in [
        (AiRoutine.rival2, AiItem.potion),
        (AiRoutine.rival3, AiItem.fullRestore),
      ]) {
        expect(action(pair.$1, 31, hp: 19).item, pair.$2);
        expect(action(pair.$1, 31, hp: 20).acts, isFalse);
        expect(action(pair.$1, 32, hp: 19).acts, isFalse);
      }
    });

    test('Bruno usa X Defend', () {
      expect(action(AiRoutine.bruno, 63).item, AiItem.xDefend);
      expect(action(AiRoutine.bruno, 64).acts, isFalse);
    });

    test('Agatha troca abaixo de 8%, cura abaixo de 1/4', () {
      expect(action(AiRoutine.agatha, 19).switchMon, isTrue);
      expect(action(AiRoutine.agatha, 19, healthy: 1).acts, isFalse);
      expect(
        action(AiRoutine.agatha, 20, hp: 24).item,
        AiItem.superPotion,
      );
      expect(action(AiRoutine.agatha, 127, hp: 25).acts, isFalse);
      expect(action(AiRoutine.agatha, 128, hp: 24).acts, isFalse);
    });
  });
}
