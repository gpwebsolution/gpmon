import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/script/script_engine.dart';
import 'package:gpmon/game/script/scripts.dart';

class _Host implements ScriptHost {
  final Map<String, int> items = {};
  final Set<String> flags = {};
  final List<String> texts = [];
  final List<String> shops = [];
  final List<String> creatures = [];
  final List<String> warps = [];
  final List<String> battles = [];
  final List<String> sfx = [];
  int heals = 0;
  bool battleWin = true;
  int choice = 0;
  int money = 0;

  @override
  Future<void> showText(List<String> pages) async => texts.addAll(pages);

  @override
  Future<int> showChoice(List<String> pages, List<String> labels) async =>
      choice;

  @override
  Future<int> showChoiceWith(List<String> pages, List<String> labels,
          {String? portrait}) async =>
      0;

  @override
  Future<bool> runBattle(String trainerId) async {
    battles.add(trainerId);
    return battleWin;
  }

  @override
  void setFlag(String flag) => flags.add(flag);

  @override
  void clearFlag(String flag) => flags.remove(flag);

  @override
  bool hasFlag(String flag) => flags.contains(flag);

  @override
  int get badgeCount => 0;

  @override
  int itemCount(String itemId) => items[itemId] ?? 0;

  @override
  bool hasSpecies(String speciesId) => false;

  @override
  void giveItem(String itemId, int count) =>
      items[itemId] = itemCount(itemId) + count;

  @override
  bool takeItem(String itemId, int count) {
    if (itemCount(itemId) < count) return false;
    items[itemId] = itemCount(itemId) - count;
    return true;
  }

  @override
  bool takeSpecies(String speciesId) => false;

  @override
  void giveCreature(String species, int level) =>
      creatures.add('$species:$level');

  @override
  void giveMoney(int amount) => money += amount;

  @override
  int get moneyCount => money;

  @override
  void takeMoney(int amount) => money -= amount;

  @override
  void healParty() => heals++;

  @override
  Future<void> warp(String mapId, int x, int y, String dir) async =>
      warps.add('$mapId:$x:$y:$dir');

  @override
  void playSfx(String asset) => sfx.add(asset);

  @override
  void playBgm(String asset) {}

  @override
  void emote(String npcId, String emote) {}

  @override
  void openShop(String shopId) => shops.add(shopId);

  @override
  void openPc() {}

  @override
  void openDex() {}

  @override
  Future<void> fade(bool out) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  test('carrega scripts de efeito e o índice de vínculos', () {
    expect(Scripts.isLoaded, isTrue);
    expect(Scripts.bindings.length, 145);
    expect(Scripts.bindings['TEXT_FIGHTINGDOJO_KARATE_MASTER'],
        'gen1_fightingdojokaratemastertext');
    expect(Scripts.bindings['TEXT_ROUTE1_YOUNGSTER1'],
        'gen1_route1youngster1text');
    expect(Scripts.bindings['TEXT_ROCKETHIDEOUTELEVATOR'],
        'gen1_rockethideoutelevator');
    expect(Scripts.bindings['TEXT_SILPHCOELEVATOR_ELEVATOR'],
        'gen1_silphcoelevator');
    expect(Scripts.bindings['TEXT_REDSHOUSE1F_MOM'], 'gen1_redshouse1fmomtext');
    expect(Scripts.bindings['TEXT_CERULEANCITY_ROCKET'],
        'gen1_ceruleancityrockettext');
    expect(Scripts.bindings['TEXT_BILLSHOUSE_BILL_POKEMON'],
        'gen1_billshousebillpokemontext');
    expect(Scripts.bindings['TEXT_GAMECORNER_ROCKET'],
        'gen1_gamecornerrockettext');
    expect(Scripts.bindings['TEXT_GAMECORNER_POSTER'], 'gen1_gamecornerposter');
    for (final scriptId in Scripts.bindings.values) {
      expect(Scripts.engine.get(scriptId), isNotNull, reason: scriptId);
    }
  });

  test('scripts automáticos nomeiam o item recebido sem placeholder', () {
    const expected = {
      'gen1_billshousebillsstickettext': 'Bilhete St. Ana',
      'gen1_blueshousedaisysittingtext': 'um Mapa!',
      'gen1_celadoncitygramps3text': 'a MT41!',
      'gen1_celadondinergymguidetext': 'a Porta-Fichas!',
      'gen1_celadonmart3fclerktext': 'a MT18!',
      'gen1_cinnabarlabmetronomeroomscientist1text': 'a MT35!',
      'gen1_copycatshouse2fcopycattext': 'a MT31!',
      'gen1_fuchsiagoodrodhousefishinggurutext': 'uma Vara Boa!',
      'gen1_mrfujishousemrfujitext': 'a Poké Flauta!',
      'gen1_mrpsychicshousemrpsychictext': 'a MT29!',
      'gen1_route12superrodhousefishinggurutext': 'a Super Vara!',
      'gen1_route1youngster1text': 'uma Poção!',
      'gen1_safarizonesecrethousefishinggurutext': 'a MO03!',
      'gen1_silphco11fsilphpresidenttext': 'uma Bola Mestra!',
      'gen1_silphco2fsilphworkerftext': 'a MT36!',
      'gen1_ssannecaptainsroomcaptaintext': 'a MO01!',
      'gen1_vermilionoldrodhousefishinggurutext': 'uma Vara Velha!',
      'gen1_wardenshousewardentext': 'a MO04!',
    };
    List<String> textsOf(ScriptDef script) {
      final texts = <String>[];
      void walk(List<ScriptCommand> commands) {
        for (final c in commands) {
          if (c.cmd == 'text') {
            final pages = c.args['text'];
            if (pages is List) texts.addAll(pages.whereType<String>());
          }
          walk(c.thenCommands);
          walk(c.elseCommands);
          for (final o in c.options) {
            walk(o.commands);
          }
        }
      }

      walk(script.commands);
      return texts;
    }

    for (final entry in expected.entries) {
      final script = Scripts.engine.get(entry.key)!;
      final texts = textsOf(script);
      expect(texts.join('\n'), contains('<PLAYER>'));
      expect(texts.join('\n'), contains(entry.value), reason: entry.key);
      for (final page in texts) {
        expect(
          RegExp(r'<PLAYER> (?:recebeu|ganhou)(?: ?\n(?:a |o |uma |um )?\n?!)')
              .hasMatch(page),
          isFalse,
          reason: '${entry.key}: $page',
        );
      }
    }

    for (final script in Scripts.engine.scripts.values) {
      for (final page in textsOf(script)) {
        expect(
          RegExp(r'<PLAYER> (?:recebeu|ganhou)(?: ?\n(?:a |o |uma |um )?\n?!)')
              .hasMatch(page),
          isFalse,
          reason: '${script.id}: $page',
        );
        expect(page, isNot(contains('<PKMN>')), reason: script.id);
        expect(page, isNot(contains('<PK><MN>')), reason: script.id);
      }
    }
    final oak = textsOf(
      Scripts.engine.get('gen1_championsroomoakcongratulatesplayertext')!,
    ).join('\n');
    expect(oak, contains('com seu POKéMON!'));
    expect(oak, isNot(contains('com o \n!')));
  });

  test('todos os textId vinculados existem em algum objeto de mapa', () {
    final textIds = <String>{
      for (final map in Maps.all.values) ...{
        for (final npc in map.npcs)
          if (npc.properties['textId'] is String)
            npc.properties['textId'] as String,
        ...map.signTextIds.values,
      },
    };
    // Rotinas auxiliares chamadas por scripts de mapa, sem objeto próprio.
    const auxiliary = {
      'TEXT_CHAMPIONSROOM_OAK_CONGRATULATES_PLAYER',
      'TEXT_POKEMONTOWER6F_MAROWAK_DEPARTED',
    };
    for (final textId in Scripts.bindings.keys) {
      if (auxiliary.contains(textId)) continue;
      expect(textIds, contains(textId));
    }
  });

  test('escolha SIM entrega a Vara Velha e NÃO recusa', () async {
    final script =
        Scripts.scriptForTextId('TEXT_VERMILIONOLDRODHOUSE_FISHING_GURU')!;

    final yes = _Host();
    await Scripts.run(script, yes);
    expect(yes.items['old_rod'], 1);
    expect(yes.flags, contains('status:wstatusflags1:bit_got_old_rod'));

    await Scripts.run(script, yes);
    expect(yes.items['old_rod'], 1);
    expect(yes.texts.any((t) => t.contains('fisgando')), isTrue);

    final no = _Host()..choice = 1;
    await Scripts.run(script, no);
    expect(no.items['old_rod'], isNull);
    expect(no.texts.any((t) => t.contains('decepcionante')), isTrue);
  });

  test('script do jovem da Rota 1 entrega a Poção uma única vez', () async {
    final host = _Host();
    final script = Scripts.scriptForTextId('TEXT_ROUTE1_YOUNGSTER1')!;

    await Scripts.run(script, host);
    expect(host.items['potion'], 1);
    expect(host.flags, contains('event_got_potion_sample'));

    await Scripts.run(script, host);
    expect(host.items['potion'], 1);
    expect(host.texts.any((t) => t.contains('Poké Bolas')), isTrue);
  });

  test('balcão de Viridian entrega o Parcel e só vende após a Pokédex',
      () async {
    final script = Scripts.scriptForTextId('TEXT_VIRIDIANMART_CLERK')!;
    final host = _Host();

    await Scripts.run(script, host);
    expect(host.items['oaks_parcel'], 1);
    expect(host.flags, contains('event_got_oaks_parcel'));
    expect(host.shops, isEmpty);

    await Scripts.run(script, host);
    expect(host.items['oaks_parcel'], 1);
    expect(host.shops, isEmpty);

    host
      ..items.remove('oaks_parcel')
      ..flags.add('event_got_pokedex');
    await Scripts.run(script, host);
    expect(host.shops, ['viridian_mart_clerk']);
  });

  test('loja de bicicletas troca o vale pela bicicleta uma vez', () async {
    final script = Scripts.scriptForTextId('TEXT_BIKESHOP_CLERK')!;
    final host = _Host();

    await Scripts.run(script, host);
    expect(host.items['bicycle'], isNull);
    expect(host.texts.any((t) => t.contains('1.000.000')), isTrue);

    host.items['bike_voucher'] = 1;
    await Scripts.run(script, host);
    expect(host.items['bicycle'], 1);
    expect(host.items['bike_voucher'], 0);
    expect(host.flags, contains('event_got_bicycle'));

    host.flags.remove('event_got_bicycle');
    await Scripts.run(script, host);
    expect(host.items['bicycle'], 1);
    expect(host.texts.last, contains('BICICLETA'));
  });

  test('presidente do Fã Clube entrega o vale-bicicleta uma vez', () async {
    final script = Scripts.scriptForTextId('TEXT_POKEMONFANCLUB_CHAIRMAN')!;
    final host = _Host();

    await Scripts.run(script, host);
    expect(host.items['bike_voucher'], 1);
    expect(host.flags, contains('event_got_bike_voucher'));

    await Scripts.run(script, host);
    expect(host.items['bike_voucher'], 1);
    expect(host.texts.last, contains('CERULEAN'));
  });

  test('Poké Bola da mansão entrega Eevee nível 25 uma vez', () async {
    final script = Scripts.scriptForTextId(
        'TEXT_CELADONMANSION_ROOF_HOUSE_EEVEE_POKEBALL')!;
    final host = _Host();

    await Scripts.run(script, host);
    expect(host.creatures, ['eevee:25']);
    expect(host.flags, contains('event_got_eevee'));

    await Scripts.run(script, host);
    expect(host.creatures, ['eevee:25']);
    expect(host.texts.last, contains('vazia'));
  });

  test('Super Nerd do Monte Lua luta e libera os fósseis uma vez', () async {
    final script = Scripts.scriptForTextId('TEXT_MTMOONB2F_SUPER_NERD')!;
    final before = _Host();
    await Scripts.run(script, before);
    expect(before.battles, ['trainer_mt_moon_b2f_12_8']);
    expect(before.flags, contains('event_beat_mt_moon_exit_super_nerd'));
    expect(before.texts.join(' '), contains('fósseis'));
    expect(before.texts.last, contains('dividir'));

    final after = _Host()..flags.add('event_beat_mt_moon_exit_super_nerd');
    await Scripts.run(script, after);
    expect(after.battles, isEmpty);
    expect(after.texts.join(' '), contains('Vamos cada um'));

    after.flags.add('event_got_helix_fossil');
    await Scripts.run(script, after);
    expect(after.texts.join(' '), contains('ILHA CINNABAR'));
    expect(
        Data.trainers['trainer_mt_moon_b2f_12_8']?.trainerClass, 'super_nerd');
  });

  test('fósseis do Monte Lua: vitória, escolha única e flags canônicas',
      () async {
    final dome = Scripts.scriptForTextId('TEXT_MTMOONB2F_DOME_FOSSIL')!;
    final helix = Scripts.scriptForTextId('TEXT_MTMOONB2F_HELIX_FOSSIL')!;
    final host = _Host()..choice = 1;

    await Scripts.run(dome, host);
    expect(host.battles, isEmpty);
    expect(host.items['dome_fossil'], isNull);
    expect(host.texts.join(' '), contains('SUPER NERD'));
    expect(host.flags, isNot(contains('event_got_fossil')));

    host.flags.add('event_beat_mt_moon_exit_super_nerd');
    await Scripts.run(dome, host);
    expect(host.items['dome_fossil'], isNull);
    expect(host.texts.last, contains('vai ficar aqui'));

    host.choice = 0;
    await Scripts.run(dome, host);
    expect(host.items['dome_fossil'], 1);
    expect(host.items['helix_fossil'], isNull);
    expect(host.flags, contains('event_got_fossil'));
    expect(host.flags, contains('event_got_dome_fossil'));
    expect(host.texts.join(' '), contains('este é meu'));

    await Scripts.run(helix, host);
    expect(host.items['helix_fossil'], isNull);
    expect(host.texts.last, contains('já escolheu'));

    final beat = _Host()
      ..flags.add('beat:trainer_mt_moon_b2f_12_8')
      ..choice = 0;
    await Scripts.run(helix, beat);
    expect(beat.items['helix_fossil'], 1);
    expect(beat.flags, contains('event_got_fossil'));
    expect(beat.flags, contains('event_got_helix_fossil'));
  });

  test('laboratório de Cinnabar revive os três fósseis no nível 30', () async {
    final script =
        Scripts.scriptForTextId('TEXT_CINNABARLABFOSSILROOM_SCIENTIST1')!;
    for (final (item, flag, species) in [
      ('helix_fossil', 'event_gave_helix_fossil', 'omanyte:30'),
      ('dome_fossil', 'event_gave_dome_fossil', 'kabuto:30'),
      ('old_amber', 'event_gave_amber', 'aerodactyl:30'),
    ]) {
      final host = _Host()..items[item] = 1;

      await Scripts.run(script, host);
      expect(host.items[item], 0, reason: item);
      expect(host.flags, contains(flag), reason: item);
      expect(host.creatures, isEmpty, reason: item);

      await Scripts.run(script, host);
      expect(host.creatures, [species], reason: item);
      expect(host.flags, isNot(contains(flag)), reason: item);
    }
  });

  test('Dojô de Luta e Silph Co dão Hitmon e Lapras uma vez', () async {
    final lee =
        Scripts.scriptForTextId('TEXT_FIGHTINGDOJO_HITMONLEE_POKE_BALL')!;
    final chan =
        Scripts.scriptForTextId('TEXT_FIGHTINGDOJO_HITMONCHAN_POKE_BALL')!;
    final host = _Host();

    await Scripts.run(lee, host);
    expect(host.creatures, isEmpty);
    expect(host.texts.last, contains('MESTRE DE KARATÊ'));

    host.flags.add('beat:trainer_fighting_dojo_5_3');
    await Scripts.run(lee, host);
    expect(host.creatures, ['hitmonlee:30']);
    expect(
        host.flags,
        containsAll([
          'event_got_hitmon',
          'event_got_hitmonlee',
          'event_defeated_fighting_dojo',
        ]));

    host.texts.clear();
    await Scripts.run(chan, host);
    expect(host.creatures, ['hitmonlee:30']);
    expect(host.texts.join(' '), contains('ganancioso'));

    final other = _Host()..flags.add('beat:trainer_fighting_dojo_5_3');
    other.choice = 0;
    await Scripts.run(chan, other);
    expect(other.creatures, ['hitmonchan:30']);
    expect(
        other.flags,
        containsAll([
          'event_got_hitmon',
          'event_got_hitmonchan',
          'event_defeated_fighting_dojo',
        ]));

    final lapras = Scripts.scriptForTextId('TEXT_SILPHCO7F_SILPH_WORKER_M1')!;
    final silph = _Host();
    await Scripts.run(lapras, silph);
    expect(silph.creatures, ['lapras:25']);
    expect(silph.flags, contains('event_got_lapras'));
    await Scripts.run(lapras, silph);
    expect(silph.creatures, ['lapras:25']);
    expect(silph.texts.join(' '), contains('CHEFE'));

    silph.flags.add('event_beat_silph_co_giovanni');
    await Scripts.run(lapras, silph);
    expect(silph.creatures, ['lapras:25']);
    expect(silph.texts.last, contains('Salvos'));
  });

  test('Mestre de Karatê introduz, luta e libera os Hitmon do Dojô', () async {
    final script = Scripts.scriptForTextId('TEXT_FIGHTINGDOJO_KARATE_MASTER')!;
    final host = _Host();

    await Scripts.run(script, host);
    expect(host.battles, ['trainer_fighting_dojo_5_3']);
    expect(host.creatures, isEmpty);
    expect(host.texts.join('\n'), contains('KARATÊ'));
    expect(host.texts.join('\n'), contains('Derrotado'));
    expect(host.texts.join('\n'), contains('Escolha o que'));
    expect(
        host.flags,
        containsAll([
          'event_beat_karate_master',
          'beat:trainer_fighting_dojo_5_3',
          'event_beat_fighting_dojo_trainer_0',
          'event_beat_fighting_dojo_trainer_1',
          'event_beat_fighting_dojo_trainer_2',
          'event_beat_fighting_dojo_trainer_3',
          'beat:event_beat_fighting_dojo_trainer_0',
          'beat:event_beat_fighting_dojo_trainer_1',
          'beat:event_beat_fighting_dojo_trainer_2',
          'beat:event_beat_fighting_dojo_trainer_3',
        ]));

    host.texts.clear();
    await Scripts.run(script, host);
    expect(host.battles, hasLength(1));
    expect(host.texts.join('\n'), contains('Escolha o que'));

    host.flags.add('event_defeated_fighting_dojo');
    host.texts.clear();
    await Scripts.run(script, host);
    expect(host.texts.join('\n'), contains('Fique e treine'));
    expect(host.battles, hasLength(1));

    final loser = _Host()..battleWin = false;
    await Scripts.run(script, loser);
    expect(loser.battles, ['trainer_fighting_dojo_5_3']);
    expect(loser.flags, isNot(contains('event_beat_karate_master')));
    expect(loser.flags, isNot(contains('beat:trainer_fighting_dojo_5_3')));
    expect(loser.texts.join('\n'), isNot(contains('Derrotado')));

    final oldSave = _Host()..flags.add('beat:trainer_fighting_dojo_5_3');
    await Scripts.run(script, oldSave);
    expect(oldSave.battles, isEmpty);
    expect(oldSave.texts.join('\n'), contains('Escolha o que'));
  });

  test('vendedor de Magikarp cobra ¥500 e entrega uma vez', () async {
    final script =
        Scripts.scriptForTextId('TEXT_MTMOONPOKECENTER_MAGIKARP_SALESMAN')!;
    final poor = _Host();
    await Scripts.run(script, poor);
    expect(poor.creatures, isEmpty);
    expect(poor.texts.last, contains('dinheiro suficiente'));

    final host = _Host()..money = 500;
    await Scripts.run(script, host);
    expect(host.money, 0);
    expect(host.creatures, ['magikarp:5']);
    expect(host.flags, contains('event_bought_magikarp'));
    await Scripts.run(script, host);
    expect(host.creatures, ['magikarp:5']);
  });

  test('elevador do Esconderijo Rocket exige a Chave do Elevador', () async {
    final script = Scripts.scriptForTextId('TEXT_ROCKETHIDEOUTELEVATOR')!;

    final locked = _Host();
    await Scripts.run(script, locked);
    expect(locked.warps, isEmpty);
    expect(locked.texts.single, contains('chave'));

    const floors = [
      ('rocket_hideout_b1f:25:19:down'),
      ('rocket_hideout_b2f:25:19:down'),
      ('rocket_hideout_b4f:25:15:down'),
    ];
    for (var i = 0; i < floors.length; i++) {
      final host = _Host()
        ..items['lift_key'] = 1
        ..choice = i;
      await Scripts.run(script, host);
      expect(host.texts.first, contains('andar'));
      expect(host.warps, [floors[i]]);
    }
  });

  test('elevador da Silph Co. leva aos onze andares', () async {
    final script = Scripts.scriptForTextId('TEXT_SILPHCOELEVATOR_ELEVATOR')!;
    const floorX = [20, 20, 20, 20, 20, 18, 18, 18, 18, 12, 13];
    for (var floor = 1; floor <= 11; floor++) {
      final host = _Host()..choice = floor - 1;
      await Scripts.run(script, host);
      expect(host.texts.first, contains('andar'));
      final mapId = 'silph_co_${floor}f';
      final map = Maps.all[mapId]!;
      final x = floorX[floor - 1];
      expect(x, lessThan(map.width), reason: '$floor dentro do mapa');
      expect(
        map.warps
            .any((w) => w.x == x && w.y == 0 && w.toMap == 'silph_co_elevator'),
        isTrue,
        reason: 'warp do elevador em $mapId ($x,0)',
      );
      expect(host.warps, ['$mapId:$x:0:down'], reason: '$floor');
    }
  });

  test('mãe cura a equipe depois de escolher o inicial', () async {
    final script = Scripts.scriptForTextId('TEXT_REDSHOUSE1F_MOM')!;

    final before = _Host();
    await Scripts.run(script, before);
    expect(before.heals, 0);
    expect(before.texts.join(' '), contains('PROF. CARVALHO'));

    final after = _Host()..flags.add('starter');
    await Scripts.run(script, after);
    expect(after.heals, 1);
    expect(after.texts.first, contains('descansar'));
    expect(after.texts.last, contains('ótimos'));
  });

  test('Bill POKéMON explica o experimento e aceita ajuda', () async {
    final script = Scripts.scriptForTextId('TEXT_BILLSHOUSE_BILL_POKEMON')!;
    expect(script, 'gen1_billshousebillpokemontext');

    final yes = _Host();
    await Scripts.run(script, yes);
    expect(yes.flags, contains('event_bill_said_use_cell_separator'));
    expect(yes.texts.join(' '), contains('POKéMON'));
    expect(yes.texts.join(' '), contains('SEPARAÇÃO'));

    final no = _Host()..choice = 1;
    await Scripts.run(script, no);
    expect(no.flags, contains('event_bill_said_use_cell_separator'));
    expect(no.texts.join(' '), contains('em apuros'));
    expect(no.texts.join(' '), contains('SEPARAÇÃO'));
  });

  test('Rocket de Cerulean entrega TM28 só depois de vencer', () async {
    final script = Scripts.scriptForTextId('TEXT_CERULEANCITY_ROCKET')!;

    final lost = _Host()..battleWin = false;
    await Scripts.run(script, lost);
    expect(lost.battles, ['trainer_cerulean_city_30_8']);
    expect(lost.items['tm28'], isNull);
    expect(lost.flags, isNot(contains('event_got_tm28')));

    final won = _Host();
    await Scripts.run(script, won);
    expect(won.battles, ['trainer_cerulean_city_30_8']);
    expect(won.items['tm28'], 1);
    expect(won.flags, contains('event_got_tm28'));

    final again = _Host()..flags.add('event_got_tm28');
    await Scripts.run(script, again);
    expect(again.battles, isEmpty);
    expect(again.items['tm28'], isNull);
    expect(again.texts.single, contains('ROCKET'));
  });

  test('Rocket do Cassino luta uma vez e depois avisa o chefe', () async {
    final script = Scripts.scriptForTextId('TEXT_GAMECORNER_ROCKET')!;

    final host = _Host();
    await Scripts.run(script, host);
    expect(host.battles, ['trainer_game_corner_9_5']);
    expect(host.texts.join(' '), contains('CHEFE'));

    final after = _Host()..flags.add('beat:trainer_game_corner_9_5');
    await Scripts.run(script, after);
    expect(after.battles, isEmpty);
    expect(after.texts.single, contains('CHEFE'));
  });

  test('Oak recebe o Pacote, entrega a Pokédex e libera a Rota 22', () async {
    final script = Scripts.scriptForTextId('TEXT_OAKSLAB_OAK1')!;
    final host = _Host()
      ..flags.addAll([
        'starter',
        'starter:bulbasaur',
        'event_battled_rival_in_oaks_lab',
      ])
      ..items['oaks_parcel'] = 1;

    await Scripts.run(script, host);

    expect(host.items['oaks_parcel'], 0);
    expect(host.items['pokedex'], 1);
    expect(
      host.flags,
      containsAll([
        'event_got_pokedex',
        'event_oak_got_parcel',
        'event_1st_route22_rival_battle',
        'event_route22_rival_wants_battle',
      ]),
    );
    expect(host.flags, isNot(contains('event_oak_rival_cutscene')));
    expect(host.flags, isNot(contains('event_2nd_route22_rival_battle')));
    final text = host.texts.join('\n');
    expect(text, contains('PACOTE DO'));
    expect(text, contains('Vovô'));
    expect(text, contains('POKéDEX do PROF.'));
    expect(text, contains('Hahaha'));

    await Scripts.run(script, host);
    expect(host.items['pokedex'], 1);
    expect(host.texts.last, contains('esperam por você'));
  });

  test('Oak só entrega a Pokédex com o Pacote e sem repetir a cena', () async {
    final script = Scripts.scriptForTextId('TEXT_OAKSLAB_OAK1')!;
    final host = _Host()
      ..flags.addAll([
        'starter',
        'starter:bulbasaur',
        'event_battled_rival_in_oaks_lab',
      ]);

    await Scripts.run(script, host);
    expect(host.items['pokedex'], isNull);
    expect(host.flags, isNot(contains('event_got_pokedex')));
    expect(host.texts.join('\n'), contains('crie seu jovem'));

    host.flags.add('event_got_pokedex');
    await Scripts.run(script, host);
    expect(host.items['pokedex'], isNull);
    expect(host.texts.last, contains('esperam por você'));
  });

  test('Oak dá 5 Poké Bolas uma vez após a batalha da Rota 22', () async {
    final script = Scripts.scriptForTextId('TEXT_OAKSLAB_OAK1')!;
    final host = _Host()
      ..flags.addAll([
        'event_got_pokedex',
        'event_beat_route22_rival_1st_battle',
      ]);

    await Scripts.run(script, host);
    expect(host.items['poke_ball'], 5);
    expect(host.flags, contains('event_got_pokeballs_from_oak'));
    expect(host.texts.join('\n'), contains('5 POKé BOLAS'));

    await Scripts.run(script, host);
    expect(host.items['poke_ball'], 5);
    expect(host.texts.join('\n'), contains('Venha me ver'));
  });

  test('rival de Oak\'s Lab bloqueia antes do inicial e cura após vencer',
      () async {
    const trainerId = 'trainer_oaks_lab_4_3';
    final script = Scripts.scriptForTextId('TEXT_OAKSLAB_RIVAL')!;

    final before = _Host();
    await Scripts.run(script, before);
    expect(before.battles, isEmpty);
    expect(before.texts.join(' '), contains('vovô'));

    final won = _Host()..flags.add('starter');
    await Scripts.run(script, won);
    expect(won.battles, [trainerId]);
    expect(won.heals, 1);
    expect(won.flags, contains('event_battled_rival_in_oaks_lab'));

    final after = _Host()..flags.add('beat:$trainerId');
    await Scripts.run(script, after);
    expect(after.battles, isEmpty);
    expect(after.texts.single, contains('forte'));
  });

  test('os oito rivais têm batalha e texto pós-vitória vinculados', () async {
    const rivals = [
      (
        'TEXT_ROUTE22_RIVAL1',
        'trainer_route_22_25_5_rival1',
        'event_beat_route22_rival_1st_battle'
      ),
      (
        'TEXT_ROUTE22_RIVAL2',
        'trainer_route_22_25_5_rival2',
        'event_beat_route22_rival_2nd_battle'
      ),
      (
        'TEXT_CERULEANCITY_RIVAL',
        'trainer_cerulean_city_20_2',
        'event_beat_cerulean_rival'
      ),
      ('TEXT_SSANNE2F_RIVAL', 'trainer_ss_anne_2f_36_4', null),
      (
        'TEXT_POKEMONTOWER2F_RIVAL',
        'trainer_pokemon_tower_2f_14_5',
        'event_beat_pokemon_tower_rival'
      ),
      (
        'TEXT_SILPHCO7F_RIVAL',
        'trainer_silph_co_7f_3_7',
        'event_beat_silph_co_rival'
      ),
      (
        'TEXT_CHAMPIONSROOM_RIVAL',
        'trainer_champions_room_4_2',
        'event_beat_champion_rival'
      ),
    ];

    for (final (textId, trainerId, eventFlag) in rivals) {
      final script = Scripts.scriptForTextId(textId);
      expect(script, isNotNull, reason: textId);
      expect(Data.trainers[trainerId], isNotNull, reason: trainerId);

      final won = _Host();
      await Scripts.run(script!, won);
      expect(won.battles, [trainerId], reason: textId);
      expect(won.texts, isNotEmpty, reason: textId);
      if (eventFlag != null) {
        expect(won.flags, contains(eventFlag), reason: textId);
      }

      final after = _Host()..flags.add('beat:$trainerId');
      await Scripts.run(script, after);
      expect(after.battles, isEmpty, reason: textId);
      expect(after.texts, isNotEmpty, reason: textId);
    }
  });

  test('pôster do Cassino aciona o interruptor uma única vez', () async {
    final script = Scripts.scriptForTextId('TEXT_GAMECORNER_POSTER')!;

    final host = _Host();
    await Scripts.run(script, host);
    expect(host.flags, contains('event_found_rocket_hideout'));
    expect(host.sfx, ['sfx_switch']);

    final after = _Host()..flags.add('event_found_rocket_hideout');
    await Scripts.run(script, after);
    expect(after.sfx, isEmpty);
    expect(after.texts.single, contains('passagem'));
  });

  test('Ponte Nugget entrega PEPITA e revela o Rocket uma vez', () async {
    final script = Scripts.scriptForTextId('TEXT_ROUTE24_COOLTRAINER_M1')!;

    final lost = _Host()..battleWin = false;
    await Scripts.run(script, lost);
    expect(lost.items['nugget'], 1);
    expect(lost.flags, contains('event_got_nugget'));
    expect(lost.battles, ['trainer_route_24_11_15']);
    expect(lost.texts.join(' '), contains('EQUIPE ROCKET'));
    expect(lost.texts.last, isNot(contains('líder')));

    await Scripts.run(script, lost);
    expect(lost.items['nugget'], 1);
    expect(lost.battles, ['trainer_route_24_11_15']);
    expect(lost.texts.last, contains('líder'));

    final won = _Host();
    await Scripts.run(script, won);
    expect(won.items['nugget'], 1);
    expect(won.battles, ['trainer_route_24_11_15']);
    expect(won.texts.last, contains('líder'));

    final after = _Host()..flags.add('event_got_nugget');
    await Scripts.run(script, after);
    expect(after.items['nugget'], isNull);
    expect(after.battles, isEmpty);
    expect(after.texts.single, contains('líder'));
    expect(Data.trainers['trainer_route_24_11_15']?.trainerClass, 'rocket');
  });

  test('Giovanni do Rocket Hideout luta uma vez e marca a vitória', () async {
    final script = Scripts.scriptForTextId('TEXT_ROCKETHIDEOUTB4F_GIOVANNI')!;
    expect(Data.trainers['trainer_rocket_hideout_b4f_25_3']?.trainerClass,
        'giovanni');

    final before = _Host();
    await Scripts.run(script, before);
    expect(before.battles, ['trainer_rocket_hideout_b4f_25_3']);
    expect(before.flags, contains('event_beat_rocket_hideout_giovanni'));
    expect(before.texts.join(' '), contains('impressionado'));
    expect(before.texts.join(' '), contains('Isso não pode ser'));
    expect(before.texts.last, contains('Espero que nos'));

    final after = _Host()..flags.add('event_beat_rocket_hideout_giovanni');
    await Scripts.run(script, after);
    expect(after.battles, isEmpty);
    expect(after.texts.join(' '), contains('Espero que nos'));

    final byBeat = _Host()..flags.add('beat:trainer_rocket_hideout_b4f_25_3');
    await Scripts.run(script, byBeat);
    expect(byBeat.battles, isEmpty);
    expect(byBeat.texts.join(' '), contains('Espero que nos'));
  });

  test('Rocket do elevador derruba a CHAVE após a batalha', () async {
    final script = Scripts.scriptForTextId('TEXT_ROCKETHIDEOUTB4F_ROCKET3')!;
    expect(Data.trainers['event_beat_rocket_hideout_4_trainer_2']?.trainerClass,
        'rocket');

    final before = _Host();
    await Scripts.run(script, before);
    expect(before.battles, ['event_beat_rocket_hideout_4_trainer_2']);
    expect(before.flags, contains('event_rocket_dropped_lift_key'));
    expect(before.texts.single, contains('elevador'));

    final after = _Host()
      ..flags.add('beat:event_beat_rocket_hideout_4_trainer_2');
    await Scripts.run(script, after);
    expect(after.battles, isEmpty);
    expect(after.flags, contains('event_rocket_dropped_lift_key'));
    expect(after.texts.single, contains('CHAVE cair'));
  });

  test('Giovanni da Silph Co. luta uma vez e marca a vitória', () async {
    final script = Scripts.scriptForTextId('TEXT_SILPHCO11F_GIOVANNI')!;
    expect(Data.trainers['trainer_silph_co_11f_6_9']?.trainerClass, 'giovanni');

    final before = _Host();
    await Scripts.run(script, before);
    expect(before.battles, ['trainer_silph_co_11f_6_9']);
    expect(before.flags, contains('event_beat_silph_co_giovanni'));
    expect(before.texts.join(' '), contains('nos encontramos'));
    expect(before.texts.join(' '), contains('Perdi de novo'));
    expect(before.texts.join(' '), contains('arruinou'));

    final after = _Host()..flags.add('event_beat_silph_co_giovanni');
    await Scripts.run(script, after);
    expect(after.battles, isEmpty);
    expect(after.texts, isEmpty);

    final byBeat = _Host()..flags.add('beat:trainer_silph_co_11f_6_9');
    await Scripts.run(script, byBeat);
    expect(byBeat.battles, isEmpty);
    expect(byBeat.texts, isEmpty);
  });

  test('enfermeira da Silph Co. cura antes de Giovanni e agradece depois',
      () async {
    final script = Scripts.scriptForTextId('TEXT_SILPHCO9F_NURSE')!;

    final before = _Host();
    await Scripts.run(script, before);
    expect(before.heals, 1);
    expect(before.texts.join(' '), contains('cochilo'));
    expect(before.texts.last, contains('desista'));

    final after = _Host()..flags.add('beat:trainer_silph_co_11f_6_9');
    await Scripts.run(script, after);
    expect(after.heals, 0);
    expect(after.texts.single, contains('obrigada'));
  });

  test('funcionários da Silph mudam de fala após derrotar Giovanni', () async {
    expect(Data.trainers['trainer_silph_co_11f_6_9']?.trainerClass, 'giovanni');
    const workers = [
      ('TEXT_SILPHCO3F_SILPH_WORKER_M', 'SILFO', 'salvaram'),
      ('TEXT_SILPHCO4F_SILPH_WORKER_M', 'escondido', 'ROCKET foi embora'),
      ('TEXT_SILPHCO5F_SILPH_WORKER_M', 'alvoroçada', 'herói'),
      ('TEXT_SILPHCO6F_SILPH_WORKER_M1', 'tomaram conta', 'trabalho'),
      ('TEXT_SILPHCO6F_SILPH_WORKER_M2', 'Me ajude', 'noivos'),
      ('TEXT_SILPHCO6F_SILPH_WORKER_F1', 'covarde', 'casar'),
      ('TEXT_SILPHCO6F_SILPH_WORKER_F2', 'mundo', 'fugiu'),
      ('TEXT_SILPHCO6F_SILPH_WORKER_M3', 'SILFO', 'trabalhar'),
      ('TEXT_SILPHCO7F_SILPH_WORKER_M2', 'BOLA MESTRA', 'Cancelamos'),
      ('TEXT_SILPHCO7F_SILPH_WORKER_M3', 'dominasse', 'expulsou'),
      ('TEXT_SILPHCO7F_SILPH_WORKER_M4', 'perigoso', 'Seguro'),
      ('TEXT_SILPHCO8F_SILPH_WORKER_M', 'acabada', 'salvar'),
      ('TEXT_SILPHCO10F_SILPH_WORKER_F', 'assustada', 'chorando'),
    ];
    for (final (textId, beforeText, afterText) in workers) {
      final script = Scripts.scriptForTextId(textId);
      expect(script, isNotNull, reason: textId);
      final before = _Host();
      await Scripts.run(script!, before);
      expect(before.texts.join(' '), contains(beforeText), reason: textId);

      for (final flag in [
        'beat:trainer_silph_co_11f_6_9',
        'event_beat_silph_co_giovanni',
      ]) {
        final after = _Host()..flags.add(flag);
        await Scripts.run(script, after);
        expect(after.texts.join(' '), contains(afterText),
            reason: '$textId/$flag');
      }
    }
  });
}
