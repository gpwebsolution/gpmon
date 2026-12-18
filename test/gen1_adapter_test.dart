import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data/gen1_adapter.dart';
import 'package:gpmon/game/data/models.dart';

Map<String, dynamic> _load(String name) {
  final file = File('assets/data/gen1/$name');
  if (!file.existsSync()) {
    throw StateError('faltando ${file.path}');
  }
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

void main() {
  late Gen1Data data;

  setUpAll(() {
    data = Gen1DataAdapter.build(
      types: _load('types.json'),
      moves: _load('moves.json'),
      items: _load('items.json'),
      species: _load('species.json'),
      wild: _load('wild_red.json'),
      wildBlue: _load('wild_blue.json'),
      marts: _load('marts.json'),
      trainers: _load('trainers.json'),
      dialogue: _load('trainer_dialogue.json'),
      instances: _load('trainer_instances.json'),
    );
  });

  test('converte 151 espécies, 165 golpes e 138 itens/máquinas', () {
    expect(data.species, hasLength(151));
    expect(data.moves, hasLength(165));
    expect(data.items, hasLength(138));
    expect(data.species.keys.toSet(), hasLength(151));
    expect(data.moves.keys.toSet(), hasLength(165));
  });

  test('tabelas selvagens Red e Blue são distintas', () {
    expect(data.encounters, hasLength(57));
    expect(data.encountersBlue, hasLength(57));
    expect(
      data.encounters['route_22']!.slots.map((s) => s.species).toList(),
      isNot(data.encountersBlue['route_22']!.slots.map((s) => s.species)),
    );
  });

  test('tabela de tipos usa fatores 2/1/0.5/0', () {
    expect(data.typeChart.multiplier(ElementType.fire, ElementType.grass), 2.0);
    expect(data.typeChart.multiplier(ElementType.water, ElementType.fire), 2.0);
    expect(data.typeChart.multiplier(ElementType.electric, ElementType.ground),
        0.0);
    expect(
        data.typeChart.multiplier(ElementType.normal, ElementType.rock), 0.5);
    expect(
        data.typeChart.multiplier(ElementType.normal, ElementType.normal), 1.0);
    expect(
        data.typeChart.multiplier(ElementType.ghost, ElementType.psychic), 0.0);
  });

  test('Pikachu elétrico puro, MEDIUM_FAST e pedra do trovão', () {
    final pikachu = data.species['pikachu']!;
    expect(pikachu.name, 'PIKACHU');
    expect(pikachu.types, [ElementType.electric]);
    expect(pikachu.hp, 35);
    expect(pikachu.atk, 55);
    expect(pikachu.def, 30);
    expect(pikachu.spd, 90);
    expect(pikachu.special, 50);
    expect(pikachu.xpYield, 82);
    expect(pikachu.captureRate, 190);
    expect(pikachu.growth, Growth.medium);
    expect(pikachu.height, 0.4);
    expect(pikachu.weight, 5.9);
    expect(pikachu.evolutions, hasLength(1));
    final evo = pikachu.evolutions.single;
    expect(evo.method, EvoMethod.stone);
    expect(evo.to, 'raichu');
    expect(evo.item, 'thunder_stone');
    expect(data.items['thunder_stone']!.isStone, isTrue);
  });

  test('Bulbasaur MEDIUM_SLOW, nível 16, altura/peso e texto da Pokédex', () {
    final bulba = data.species['bulbasaur']!;
    expect(bulba.types, [ElementType.grass, ElementType.poison]);
    expect(bulba.growth, Growth.mediumSlow);
    expect(bulba.category, 'SEED');
    expect(bulba.height, 0.7);
    expect(bulba.weight, 6.8);
    expect(bulba.description.toLowerCase(), contains('strange seed'));
    final evo = bulba.evolutions.single;
    expect(evo.method, EvoMethod.level);
    expect(evo.level, 16);
    expect(evo.to, 'ivysaur');
    expect(evo.item, isNull);
  });

  test('as quatro curvas usadas pelas espécies mapeiam para o runtime', () {
    expect(data.species['clefairy']!.growth, Growth.fast);
    expect(data.species['onix']!.growth, Growth.medium);
    expect(data.species['mewtwo']!.growth, Growth.slow);
    expect(data.species['charmander']!.growth, Growth.mediumSlow);
  });

  test('golpes mantêm efeitos declarativos e campos derivados do Red', () {
    final ember = data.moves['ember']!;
    expect(ember.name, 'EMBER');
    expect(ember.category, MoveCategory.special);
    expect(ember.inflicts, Status.burn);
    expect(ember.inflictChance, 10);

    final slash = data.moves['slash']!;
    expect(slash.highCrit, isTrue);
    expect(slash.power, 70);

    final quick = data.moves['quick_attack']!;
    expect(quick.priority, 1);
    expect(data.moves['counter']!.priority, -1);

    final fury = data.moves['fury_attack']!;
    expect(fury.minHits, 2);
    expect(fury.maxHits, 5);

    final doubleEdge = data.moves['double_edge']!;
    expect(doubleEdge.recoil, 25);

    final megaDrain = data.moves['mega_drain']!;
    expect(megaDrain.drain, 50);

    final toss = data.moves['seismic_toss']!;
    expect(toss.effects.single.kind, 'fixedDamage');

    final bide = data.moves['bide']!;
    expect(bide.effects.single.kind, 'deferred');
    expect(bide.effects.single.stringParam('effect'), 'BIDE_EFFECT');

    final struggle = data.moves['struggle']!;
    expect(struggle.name, 'STRUGGLE');
    expect(struggle.recoil, 25);

    final deferred = data.moves.values
        .where((m) => m.effects.any((e) => e.kind == 'deferred'))
        .length;
    expect(deferred, greaterThanOrEqualTo(20));
  });

  test('itens e máquinas usam ids snake_case e efeitos do runtime', () {
    final master = data.items['master_ball']!;
    expect(master.isBall, isTrue);
    expect(master.pocket, 'balls');
    expect(master.effect['kind'], 'capture');
    expect(master.ballKind, 'master');
    expect(data.items['great_ball']!.ballKind, 'great');
    expect(data.items['ultra_ball']!.ballKind, 'ultra');
    expect(data.items['poke_ball']!.ballKind, 'poke');

    final potion = data.items['potion']!;
    expect(potion.isMedicine, isTrue);
    expect(potion.effectInt('amount'), 20);

    final fullRestore = data.items['full_restore']!;
    expect(fullRestore.effectInt('amount'), 9999);
    expect(fullRestore.effect['curesAll'], isTrue);

    final tm = data.items['tm01']!;
    expect(tm.isTm, isTrue);
    expect(tm.effect['kind'], 'teach');
    expect(tm.effect['move'], 'mega_punch');
    expect(tm.effect['hm'], isFalse);

    final hm = data.items['hm01']!;
    expect(hm.isTm, isTrue);
    expect(hm.effect['move'], 'cut');
    expect(hm.effect['hm'], isTrue);
  });

  test('encontros selvagens usam pesos do Red e dex vira slug', () {
    expect(data.encounters, hasLength(57));
    final route1 = data.encounters['route_1']!;
    expect(route1.rate, 25);
    expect(route1.slots, hasLength(10));
    expect(route1.slots.first.species, 'pidgey');
    expect(route1.slots.first.minLevel, 3);
    expect(route1.slots.first.maxLevel, 3);
    expect(route1.slots.first.weight, 51);
    expect(route1.slots[2].species, 'rattata');
    expect(route1.slots[8].weight, 11);
    expect(route1.slots[9].weight, 3);
    expect(route1.totalWeight, 256);

    final sea = data.encounters['sea_routes_water']!;
    expect(sea.slots.first.species, 'tentacool');
    expect(sea.slots.first.minLevel, 5);
    expect(data.species.containsKey(sea.slots.first.species), isTrue);
  });

  test('lojas usam itens e preços do runtime', () {
    expect(data.shops, hasLength(16));
    final mart = data.shops['viridian_mart_clerk']!;
    expect(mart.name, 'Viridian Mart Clerk');
    expect(mart.entries, hasLength(4));
    expect(mart.entries.first.item, 'poke_ball');
    expect(mart.entries.first.price, 200);
    expect(mart.entries[1].item, 'antidote');
    expect(mart.entries[1].price, 100);
    for (final shop in data.shops.values) {
      for (final entry in shop.entries) {
        expect(data.items.containsKey(entry.item), isTrue,
            reason: '${shop.id} vende ${entry.item}');
      }
    }
  });

  test('55 máquinas viram TmDef ligadas a golpe e item', () {
    expect(data.tms, hasLength(55));
    final tm = data.tms['tm01']!;
    expect(tm.move, 'mega_punch');
    expect(tm.item, 'tm01');
    expect(tm.hm, isFalse);
    final hm = data.tms['hm01']!;
    expect(hm.move, 'cut');
    expect(hm.hm, isTrue);
    for (final entry in data.tms.values) {
      expect(data.items.containsKey(entry.item), isTrue);
      expect(data.moves.containsKey(entry.move), isTrue);
    }
  });

  test('referências cruzadas de learnset, evolução e item são válidas', () {
    for (final sp in data.species.values) {
      for (final learn in sp.learnset) {
        expect(data.moves.containsKey(learn.move), isTrue,
            reason: '${sp.id} aprende ${learn.move}');
      }
      for (final evo in sp.evolutions) {
        expect(data.species.containsKey(evo.to), isTrue,
            reason: '${sp.id} evolui para ${evo.to}');
        final item = evo.item;
        if (item != null) {
          expect(data.items.containsKey(item), isTrue,
              reason: '${sp.id} usa $item');
        }
      }
    }
  });

  test('47 classes de treinador com parties em slug e IA do Red', () {
    expect(data.trainerClasses, hasLength(47));
    final youngster = data.trainerClasses['youngster']!;
    expect(youngster.number, 1);
    expect(youngster.name, 'YOUNGSTER');
    expect(youngster.baseMoney, 1500);
    expect(youngster.parties, hasLength(13));
    expect(youngster.parties.first.map((m) => m.species), ['rattata', 'ekans']);
    expect(youngster.parties.first.map((m) => m.level), [11, 11]);
    expect(youngster.moveChoiceMods, isEmpty);
    expect(youngster.aiRoutine, 'GenericAI');
    expect(youngster.aiUses, 3);

    final brock = data.trainerClasses['brock']!;
    expect(brock.aiRoutine, 'BrockAI');
    expect(brock.aiUses, 5);
    for (final trainer in data.trainerClasses.values) {
      expect(trainer.portraitAsset,
          'assets/images/trainers/${trainer.number.toString().padLeft(3, '0')}.png');
      expect(File(trainer.portraitAsset).existsSync(), isTrue,
          reason: trainer.portraitAsset);
      for (final party in trainer.parties) {
        for (final mon in party) {
          expect(data.species.containsKey(mon.species), isTrue,
              reason: '${trainer.id} usa ${mon.species}');
        }
      }
    }
  });

  test('322 eventos de treinador com falas achatadas por página', () {
    expect(data.trainerEvents, hasLength(322));
    expect(data.trainerEvents.map((e) => e.event).toSet(), hasLength(322));

    final agatha = data.trainerEvents
        .firstWhere((e) => e.event == 'EVENT_BEAT_AGATHAS_ROOM_TRAINER_0');
    expect(agatha.map, 'AgathasRoom');
    expect(agatha.mapId, 'agathas_room');
    expect(agatha.header, 'AgathasRoomTrainerHeader0');
    expect(agatha.sight, 0);
    expect(agatha.before, hasLength(5));
    expect(agatha.before.first, 'I am AGATHA of\nthe ELITE FOUR!');
    expect(agatha.end.single, 'Oh ho!\nYou\'re something\nspecial, child!');
    expect(agatha.after, hasLength(2));

    for (final event in data.trainerEvents) {
      expect(event.before, isNotEmpty, reason: event.event);
      expect(event.end, isNotEmpty, reason: event.event);
      expect(event.after, isNotEmpty, reason: event.event);
      expect(event.sight, inInclusiveRange(0, 15));
    }
  });

  test('334 treinadores de mapa ligados a classe/party e evento', () {
    expect(data.trainerInstances, hasLength(334));
    final withEvent = data.trainerInstances.where((i) => i.event != null);
    expect(withEvent, hasLength(310));
    expect(data.trainerInstances.where((i) => i.event == null), hasLength(24));
    expect(withEvent.map((i) => i.event).toSet(), hasLength(310));

    final celadon = data.trainerInstances.firstWhere(
      (i) => i.text == 'TEXT_CELADONGYM_COOLTRAINER_F1',
    );
    expect(celadon.map, 'CeladonGym');
    expect(celadon.mapId, 'celadon_gym');
    expect(celadon.sprite, 'SPRITE_COOLTRAINER_F');
    expect(celadon.trainerClass, 'lass');
    expect(celadon.party, 17);
    expect(celadon.event, 'EVENT_BEAT_CELADON_GYM_TRAINER_0');
    expect(celadon.sight, 2);
    expect(celadon.before, isNotEmpty);
    expect(celadon.before.any((page) => page.contains('\n')), isTrue);

    final erika = data.trainerInstances
        .firstWhere((i) => i.text == 'TEXT_CELADONGYM_ERIKA');
    expect(erika.trainerClass, 'erika');
    expect(erika.party, 1);
    expect(erika.event, isNull);
    expect(erika.sight, isNull);
    expect(erika.before, isEmpty);

    for (final instance in data.trainerInstances) {
      final trainer = data.trainerClasses[instance.trainerClass];
      expect(trainer, isNotNull,
          reason: '${instance.map} usa ${instance.trainerClass}');
      expect(instance.party, inInclusiveRange(1, trainer!.parties.length));
      if (instance.event != null) {
        expect(
          data.trainerEvents.any((e) => e.event == instance.event),
          isTrue,
          reason: '${instance.map} usa ${instance.event}',
        );
        expect(instance.before, isNotEmpty);
      }
    }
  });
}
