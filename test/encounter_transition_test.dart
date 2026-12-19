import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/encounter_transition.dart';
import 'package:gpmon/game/options.dart';

/// Mesma métrica de `tools/build_map_palettes.py` (HSV 60–180°, S>0.12, V>0.10).
bool _isGreen(Color c) {
  final maxc = math.max(c.r, math.max(c.g, c.b));
  final minc = math.min(c.r, math.min(c.g, c.b));
  final delta = maxc - minc;
  final s = maxc == 0 ? 0.0 : delta / maxc;
  final v = maxc;
  if (delta == 0) return false;
  double h;
  if (maxc == c.r) {
    h = ((c.g - c.b) / delta) % 6;
  } else if (maxc == c.g) {
    h = (c.b - c.r) / delta + 2;
  } else {
    h = (c.r - c.g) / delta + 4;
  }
  h /= 6;
  if (h < 0) h += 1;
  return h >= 60 / 360 && h <= 180 / 360 && s > 0.12 && v > 0.10;
}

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

  test('contexto de treinador usa a classe Gen 1 quando o sprite é genérico',
      () {
    expect(
      encounterKindForTrainer(
        'trainer_pewter_gym_4_1',
        'sprite_super_nerd',
        trainerClass: 'brock',
      ),
      EncounterKind.leader,
    );
    expect(
      encounterKindForTrainer(
        'trainer_oaks_lab_4_3',
        'sprite_blue',
        trainerClass: 'rival1',
      ),
      EncounterKind.rival,
    );
    expect(
      encounterKindForTrainer(
        'trainer_loreleis_room_5_2',
        'sprite_lorelei',
        trainerClass: 'lorelei',
      ),
      EncounterKind.elite,
    );
    expect(
      encounterKindForTrainer(
        'trainer_agathas_room_5_2',
        'sprite_agatha',
        trainerClass: 'agatha',
      ),
      EncounterKind.elite,
    );
    expect(
      encounterKindForTrainer(
        'trainer_champion_room',
        'sprite_blue',
        trainerClass: 'chief',
      ),
      EncounterKind.champion,
    );
    expect(
      encounterKindForTrainer(
        'trainer_viridian_gym_2_1',
        'sprite_giovanni',
        trainerClass: 'giovanni',
      ),
      EncounterKind.leader,
    );
    expect(
      encounterKindForTrainer(
        'trainer_route_3_10_5',
        'sprite_youngster',
        trainerClass: 'youngster',
      ),
      EncounterKind.trainer,
    );
  });

  test('encontro raro/lendário usa flash e duração próprios', () {
    expect(encounterKindForWild('grass', rare: true), EncounterKind.rare);
    expect(encounterKindForWild('water', rare: true), EncounterKind.rare);
    final rare = EncounterTransition.of(EncounterKind.rare);
    final wild = EncounterTransition.of(EncounterKind.wild);
    expect(rare.seconds, greaterThan(wild.seconds));
    expect(rare.flash.first, isNot(wild.flash.first));
    expect(rare.trainerAlert, isFalse);
  });

  test('todo contexto tem flash de 4 fases e duração positiva', () {
    for (final kind in EncounterKind.values) {
      final t = EncounterTransition.of(kind);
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

  test('flash de encontro respeita reduceFlashes', () {
    final wild = EncounterTransition.of(EncounterKind.wild);
    for (final t in [
      0.0,
      wild.seconds * 0.15,
      wild.seconds * 0.25,
      wild.seconds
    ]) {
      final full = wild.flashColor(t);
      final reduced = wild.flashColor(t, reduced: true);
      expect(full.a, 1);
      expect(reduced.a, closeTo(reducedFlashCap, 1e-9));
    }
  });
  test('nenhuma transição de encontro pisca verde', () {
    for (final kind in EncounterKind.values) {
      final t = EncounterTransition.of(kind);
      for (var i = 0; i < t.flash.length; i++) {
        expect(_isGreen(t.flash[i]), isFalse,
            reason: '$kind fase $i não pode ser verde');
      }
    }
  });
}
