import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world_game.dart';
import 'package:gpmon/ui/fx/atlas.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await FxAtlas.load();
  });

  test('todo NPC tem sprite próprio no atlas', () {
    final sprites = <String>{};
    for (final map in Maps.all.values) {
      for (final npc in map.npcs) {
        if (npc.sprite == 'static') continue;
        if (npc.sprite == 'poke_ball') {
          expect(
            File('assets/images/chars/gen1/poke_ball.png').existsSync(),
            isTrue,
            reason: '${map.id}/${npc.id} usa o sprite nativo poke_ball',
          );
          sprites.add(npc.sprite);
          continue;
        }
        expect(FxAtlas.maybe('world_${npc.sprite}'), isNotNull,
            reason: '${map.id}/${npc.id} usa ${npc.sprite}');
        sprites.add(npc.sprite);
      }
    }
    expect(sprites,
        containsAll(['nurse', 'prof', 'rival', 'trainer', 'villager']));
    expect(sprites, contains('poke_ball'));
  });

  test('itens do chão têm ícone e respeitam a flag de coleta', () {
    const gated = {'silph_scope', 'lift_key'};
    for (final map in Maps.all.values) {
      for (final item in map.items) {
        final def = Data.items[item.itemId];
        expect(def, isNotNull, reason: '${map.id}/${item.itemId}');
        if (File(def!.iconAsset).existsSync()) {
          expect(File(def.iconAsset).lengthSync(), greaterThan(0),
              reason: def.iconAsset);
        }
        if (item.hidden) {
          expect(floorItemVisible(item, const {}), isFalse);
          if (item.flag != null) {
            expect(floorItemVisible(item, {item.flag!}), isFalse);
          }
        } else if (gated.contains(item.itemId)) {
          expect(floorItemVisible(item, const {}), isFalse);
        } else {
          expect(floorItemVisible(item, const {}), isTrue);
          if (item.flag != null) {
            expect(floorItemVisible(item, {item.flag!}), isFalse);
          }
        }
      }
    }
  });

  test('SILFOSCÓPIO e CHAVE DO ELEVADOR dependem dos eventos do Rocket', () {
    final map = Maps.get('rocket_hideout_b4f');
    final scope = map.items.singleWhere((i) => i.itemId == 'silph_scope');
    final key = map.items.singleWhere((i) => i.itemId == 'lift_key');

    expect(floorItemVisible(scope, const {}), isFalse);
    expect(floorItemVisible(scope, {'event_beat_rocket_hideout_giovanni'}),
        isTrue);
    expect(floorItemVisible(scope, {'beat:trainer_rocket_hideout_b4f_25_3'}),
        isTrue);
    expect(floorItemVisible(scope, {scope.flag!}), isFalse);

    expect(floorItemVisible(key, const {}), isFalse);
    expect(floorItemVisible(key, {'event_rocket_dropped_lift_key'}), isTrue);
    expect(floorItemVisible(key, {key.flag!}), isFalse);
  });

  test('NPCs de Saffron alternam entre Rockets e civis', () {
    final map = Maps.get('saffron_city');
    NpcDef npc(String textId) =>
        map.npcs.singleWhere((n) => n.properties['textId'] == textId);
    final rocket1 = npc('TEXT_SAFFRONCITY_ROCKET1');
    final rocket8 = npc('TEXT_SAFFRONCITY_ROCKET8');
    final rocket9 = npc('TEXT_SAFFRONCITY_ROCKET9');
    final scientist = npc('TEXT_SAFFRONCITY_SCIENTIST');
    final worker = npc('TEXT_SAFFRONCITY_SILPH_WORKER_F');

    expect(npcHiddenByStory(rocket1, const {}), isFalse);
    expect(npcHiddenByStory(rocket8, const {}), isFalse);
    expect(npcHiddenByStory(rocket9, const {}), isTrue);
    expect(npcHiddenByStory(scientist, const {}), isTrue);
    expect(npcHiddenByStory(worker, const {}), isTrue);

    final rescued = {'event_rescued_mr_fuji'};
    expect(npcHiddenByStory(rocket1, rescued), isFalse);
    expect(npcHiddenByStory(rocket8, rescued), isTrue);
    expect(npcHiddenByStory(rocket9, rescued), isFalse);
    expect(npcHiddenByStory(scientist, rescued), isTrue);

    final saved = {
      ...rescued,
      'event_beat_silph_co_giovanni',
    };
    for (var i = 1; i <= 9; i++) {
      expect(npcHiddenByStory(npc('TEXT_SAFFRONCITY_ROCKET$i'), saved), isTrue,
          reason: 'Rocket$i');
    }
    for (final id in [
      'TEXT_SAFFRONCITY_SCIENTIST',
      'TEXT_SAFFRONCITY_SILPH_WORKER_M',
      'TEXT_SAFFRONCITY_SILPH_WORKER_F',
      'TEXT_SAFFRONCITY_GENTLEMAN',
      'TEXT_SAFFRONCITY_PIDGEOT',
      'TEXT_SAFFRONCITY_ROCKER',
    ]) {
      expect(npcHiddenByStory(npc(id), saved), isFalse, reason: id);
    }
  });

  test('Casa do Bill alterna POKéMON, Bill e NPC da coleção', () {
    final map = Maps.get('bills_house');
    NpcDef npc(String textId) =>
        map.npcs.singleWhere((n) => n.properties['textId'] == textId);
    final pokemon = npc('TEXT_BILLSHOUSE_BILL_POKEMON');
    final ticket = npc('TEXT_BILLSHOUSE_BILL_SS_TICKET');
    final rare = npc('TEXT_BILLSHOUSE_BILL_CHECK_OUT_MY_RARE_POKEMON');

    expect(npcHiddenByStory(pokemon, const {}), isFalse);
    expect(npcHiddenByStory(ticket, const {}), isTrue);
    expect(npcHiddenByStory(rare, const {}), isTrue);

    final said = {'event_bill_said_use_cell_separator'};
    expect(npcHiddenByStory(pokemon, said), isTrue);
    expect(npcHiddenByStory(ticket, said), isTrue);
    expect(npcHiddenByStory(rare, said), isTrue);

    final met = {
      ...said,
      'event_used_cell_separator_on_bill',
      'event_met_bill_2',
      'event_met_bill',
    };
    expect(npcHiddenByStory(pokemon, met), isTrue);
    expect(npcHiddenByStory(ticket, met), isFalse);
    expect(npcHiddenByStory(rare, met), isTrue);

    final left = {
      ...met,
      'event_got_ss_ticket',
      'event_left_bills_house_after_helping',
    };
    expect(npcHiddenByStory(pokemon, left), isTrue);
    expect(npcHiddenByStory(ticket, left), isTrue);
    expect(npcHiddenByStory(rare, left), isFalse);
  });

  test('guardas e Rocket de Cerulean mudam após Bill ou TM28', () {
    final map = Maps.get('cerulean_city');
    NpcDef npc(String textId) =>
        map.npcs.singleWhere((n) => n.properties['textId'] == textId);
    final guard1 = npc('TEXT_CERULEANCITY_GUARD1');
    final guard2 = npc('TEXT_CERULEANCITY_GUARD2');
    final rocket = npc('TEXT_CERULEANCITY_ROCKET');

    expect(npcHiddenByStory(guard1, const {}), isTrue);
    expect(npcHiddenByStory(guard2, const {}), isFalse);
    expect(npcHiddenByStory(rocket, const {}), isFalse);

    final bilhete = {'event_got_ss_ticket'};
    expect(npcHiddenByStory(guard1, bilhete), isFalse);
    expect(npcHiddenByStory(guard2, bilhete), isTrue);
    expect(npcHiddenByStory(rocket, bilhete), isFalse);

    final tm = {'event_got_tm28'};
    expect(npcHiddenByStory(guard1, tm), isFalse);
    expect(npcHiddenByStory(guard2, tm), isTrue);
    expect(npcHiddenByStory(rocket, tm), isTrue);
  });

  test('Rota 25 restaura Bill ou libera a coleção após o bilhete', () {
    final said = {'event_bill_said_use_cell_separator'};
    applyRoute25BillToggle(said);
    expect(said, isEmpty);

    final met = {
      'event_bill_said_use_cell_separator',
      'event_met_bill_2',
    };
    applyRoute25BillToggle(met);
    expect(met, isNot(contains('event_left_bills_house_after_helping')));
    expect(met, contains('event_bill_said_use_cell_separator'));

    final done = {...met, 'event_got_ss_ticket'};
    applyRoute25BillToggle(done);
    expect(done, contains('event_left_bills_house_after_helping'));
  });

  test('vitória sobre Giovanni limpa treinadores da Silph e Rocket B4F', () {
    final giovanni = Maps.get('rocket_hideout_b4f').npcs.singleWhere(
        (n) => n.properties['textId'] == 'TEXT_ROCKETHIDEOUTB4F_GIOVANNI');
    expect(npcHiddenByStory(giovanni, const {}), isFalse);
    expect(npcHiddenByStory(giovanni, {'event_beat_rocket_hideout_giovanni'}),
        isTrue);
    expect(npcHiddenByStory(giovanni, {'beat:trainer_rocket_hideout_b4f_25_3'}),
        isTrue);

    NpcDef silphNpc(String mapId, String textId) => Maps.get(mapId)
        .npcs
        .singleWhere((n) => n.properties['textId'] == textId);

    final silphGiovanni = silphNpc('silph_co_11f', 'TEXT_SILPHCO11F_GIOVANNI');
    final rocket = silphNpc('silph_co_11f', 'TEXT_SILPHCO11F_ROCKET1');
    final rival = silphNpc('silph_co_7f', 'TEXT_SILPHCO7F_RIVAL');
    final talk = silphNpc('silph_co_7f', 'TEXT_SILPHCO7F_SILPH_WORKER_M1');
    final saved = {'event_beat_silph_co_giovanni'};
    expect(npcHiddenByStory(silphGiovanni, const {}), isFalse);
    expect(npcHiddenByStory(silphGiovanni, saved), isTrue);
    expect(npcHiddenByStory(rocket, saved), isTrue);
    expect(npcHiddenByStory(rocket, {'beat:trainer_silph_co_11f_6_9'}), isTrue);
    expect(npcHiddenByStory(rival, saved), isFalse);
    expect(npcHiddenByStory(talk, saved), isFalse);
  });

  test('placa de pressão alterna entre solta e pressionada', () {
    expect(plateFrame(pressed: false, time: 0), 0);
    expect(plateFrame(pressed: false, time: 1), inInclusiveRange(0, 1));
    expect(plateFrame(pressed: true, time: 0), 2);
    expect(plateFrame(pressed: true, time: 0.5), 3);
    expect(floorItemBob(0, 2, 3).abs(), lessThanOrEqualTo(1));
    for (final map in Maps.all.values) {
      for (final trigger in map.triggers) {
        if (trigger.visual == 'plate') {
          expect(trigger.contains(trigger.x, trigger.y), isTrue);
        }
      }
    }
  });

  test('placas e itens têm arte no mundo', () {
    expect(FxAtlas.sprite('world_plate').frames, 4);
    expect(FxAtlas.sprite('world_sign').frames, 3);
    expect(FxAtlas.sprite('world_shop').frames, 12);
  });
}
