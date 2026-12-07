import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/encounter_transition.dart';

void main() {
  test('contexto selvagem segue o bioma do mapa', () {
    expect(encounterKindForWild('grass'), EncounterKind.wild);
    expect(encounterKindForWild('water'), EncounterKind.wildWater);
    expect(encounterKindForWild('cave'), EncounterKind.wildCave);
    expect(encounterKindForWild('gym'), EncounterKind.wildGym);
    expect(encounterKindForWild('desconhecido'), EncounterKind.wild);
  });

  test('contexto de treinador segue id e sprite', () {
    expect(encounterKindForTrainer('caio', 'trainer_youngster'),
        EncounterKind.trainer);
    expect(
        encounterKindForTrainer('rival', 'trainer_rival'), EncounterKind.rival);
    expect(encounterKindForTrainer('lider', 'trainer_leader_rock'),
        EncounterKind.leader);
    expect(encounterKindForTrainer('lider2', 'trainer_leader_water'),
        EncounterKind.leader);
    expect(encounterKindForTrainer('elite3', 'trainer_elite'),
        EncounterKind.elite);
    expect(encounterKindForTrainer('champion', 'trainer_champion'),
        EncounterKind.champion);
  });

  test('encontro raro/lendário usa fanfarra e flash próprios', () {
    expect(encounterKindForWild('grass', rare: true), EncounterKind.rare);
    expect(encounterKindForWild('water', rare: true), EncounterKind.rare);
    final rare = EncounterTransition.of(EncounterKind.rare);
    final wild = EncounterTransition.of(EncounterKind.wild);
    expect(rare.jingle, 'jingle_rare');
    expect(rare.jingle, isNot(wild.jingle));
    expect(rare.seconds, greaterThan(wild.seconds));
    expect(rare.flash.first, isNot(wild.flash.first));
    expect(rare.trainerAlert, isFalse);
  });

  test('todo contexto tem jingle, flash de 4 fases e duração positiva', () {
    for (final kind in EncounterKind.values) {
      final t = EncounterTransition.of(kind);
      expect(t.jingle, isNotEmpty, reason: '$kind sem jingle');
      expect(t.seconds, greaterThan(0), reason: '$kind sem duração');
      expect(t.flash.length, 4, reason: '$kind sem flash de 4 fases');
    }
  });

  test('treinadores mais fortes têm transição mais longa e aviso', () {
    final wild = EncounterTransition.of(EncounterKind.wild);
    final trainer = EncounterTransition.of(EncounterKind.trainer);
    final leader = EncounterTransition.of(EncounterKind.leader);
    final champion = EncounterTransition.of(EncounterKind.champion);

    expect(wild.trainerAlert, isFalse);
    expect(trainer.trainerAlert, isTrue);
    expect(trainer.seconds, greaterThan(wild.seconds));
    expect(champion.seconds, greaterThan(leader.seconds));
    expect(leader.seconds, greaterThanOrEqualTo(trainer.seconds));
  });

  test('flash muda de cor por contexto e por fase', () {
    final wild = EncounterTransition.of(EncounterKind.wild);
    final champion = EncounterTransition.of(EncounterKind.champion);

    expect(wild.flash.first, isNot(champion.flash.first));
    expect(champion.flashColor(0), champion.flash[0]);
    expect(champion.flashColor(champion.seconds * 0.15), champion.flash[1]);
    expect(champion.flashColor(champion.seconds * 0.25), champion.flash[2]);
    expect(champion.flashColor(champion.seconds * 0.90), champion.flash[3]);
    expect(wild.flashColor(wild.seconds * 0.90), wild.flash[3]);
  });
}
