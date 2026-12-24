import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/data/gen1_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late GameData data;

  setUpAll(() async {
    data = await Gen1DataLoader().load();
  });

  test('carrega as 151 espécies com stats planos e evoluções', () {
    expect(data.species.length, 151);
    final bulbasaur = data.species['bulbasaur']!;
    expect(bulbasaur.types, [ElementType.grass, ElementType.poison]);
    expect(bulbasaur.hp, 45);
    expect(bulbasaur.growth, Growth.mediumSlow);
    expect(bulbasaur.evolutions.single.to, 'ivysaur');
    expect(bulbasaur.evolutions.single.level, 16);
    expect(bulbasaur.description, isNotEmpty);
  });

  test('as 151 espécies apontam para sprites nativos existentes', () {
    expect(data.species.length, 151);
    final dexes = <int>{};
    for (final species in data.species.values) {
      expect(species.dex, inInclusiveRange(1, 151), reason: species.id);
      dexes.add(species.dex);
      expect(File(species.frontAsset).existsSync(), isTrue, reason: species.id);
      expect(File(species.backAsset).existsSync(), isTrue, reason: species.id);
      expect(species.iconAsset, contains('/pokemon/icons/'));
      expect(File(species.iconAsset).existsSync(), isTrue, reason: species.id);
    }
    expect(dexes.length, 151);
  });

  test('golpes e itens usam ids snake_case e efeitos do runtime', () {
    expect(data.moves.length, 165);
    final ember = data.moves['ember']!;
    expect(ember.name, isNotEmpty);
    expect(ember.type, ElementType.fire);
    expect(ember.power, 40);
    expect(data.struggle.id, 'struggle');

    final ball = data.items['poke_ball']!;
    expect(ball.ballKind, 'poke');
    expect(ball.category, 'ball');
    final potion = data.items['potion']!;
    expect(potion.isMedicine, isTrue);
    expect(potion.effect['kind'], 'heal');
    expect(potion.effectInt('amount'), 20);
  });

  test('máquinas viram TmDef e as 55 estão presentes', () {
    expect(data.tms.length, 55);
    final cut = data.tms['hm01']!;
    expect(cut.hm, isTrue);
    expect(cut.move, 'cut');
    expect(cut.item, 'hm01');
    expect(data.items.containsKey('tm01'), isTrue);
  });

  test('lojas, encontros e iniciais vêm dos dados da Gen 1', () {
    expect(data.shops.length, 16);
    final viridian = data.shops['viridian_mart_clerk']!;
    expect(viridian.entries, isNotEmpty);
    for (final entry in viridian.entries) {
      expect(data.items.containsKey(entry.item), isTrue, reason: entry.item);
    }

    final route3 = data.encounters['route_3']!;
    expect(route3.slots, isNotEmpty);
    for (final slot in route3.slots) {
      expect(data.species.containsKey(slot.species), isTrue,
          reason: slot.species);
    }

    expect(data.starters, ['bulbasaur', 'charmander', 'squirtle']);
  });

  test('treinadores são chaveados pelo id do objeto de mapa', () {
    final regular = data.trainers['event_beat_route_3_trainer_0']!;
    expect(regular.trainerClass.isNotEmpty, isTrue);
    expect(regular.team, isNotEmpty);
    expect(regular.lines, isNotEmpty);

    final special = data.trainers['trainer_pewter_gym_4_1']!;
    expect(special.trainerClass, 'brock');
    expect(special.team, isNotEmpty);

    for (final trainer in data.trainers.values) {
      expect(trainer.portrait, isNotEmpty, reason: trainer.id);
      expect(File(trainer.portrait).existsSync(), isTrue,
          reason: trainer.portrait);
      for (final mon in trainer.team) {
        expect(data.species.containsKey(mon.species), isTrue,
            reason: '${trainer.id}: ${mon.species}');
      }
    }
  });

  test('rivais têm as oito instâncias e times escolhidos pelo inicial', () {
    const rivalIds = {
      'trainer_oaks_lab_4_3': ('rival1', 1),
      'trainer_cerulean_city_20_2': ('rival1', 7),
      'trainer_ss_anne_2f_36_4': ('rival2', 1),
      'trainer_route_22_25_5_rival1': ('rival1', 4),
      'trainer_route_22_25_5_rival2': ('rival2', 10),
      'trainer_pokemon_tower_2f_14_5': ('rival2', 4),
      'trainer_silph_co_7f_3_7': ('rival2', 7),
      'trainer_champions_room_4_2': ('rival3', 1),
    };
    for (final entry in rivalIds.entries) {
      final rival = data.trainers[entry.key];
      expect(rival, isNotNull, reason: entry.key);
      expect(rival!.trainerClass, entry.value.$1, reason: entry.key);
    }

    final oak = data.trainers['trainer_oaks_lab_4_3']!;
    expect(oak.teamFor('bulbasaur').single.species, 'charmander');
    expect(oak.teamFor('charmander').single.species, 'squirtle');
    expect(oak.teamFor('squirtle').single.species, 'bulbasaur');

    final champion = data.trainers['trainer_champions_room_4_2']!;
    expect(champion.teamFor('bulbasaur').last.species, 'charizard');
    expect(champion.teamFor('charmander').last.species, 'blastoise');
    expect(champion.teamFor('squirtle').last.species, 'venusaur');
  });

  test('Data.load() expõe os mesmos dados', () async {
    await Data.load();
    expect(Data.species.length, 151);
    expect(Data.starters.first, 'bulbasaur');
    expect(Data.trainers['trainer_pewter_gym_4_1']!.team, isNotEmpty);
  });
}
