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
  int choice = 0;
  int money = 0;

  @override
  Future<void> showText(List<String> pages) async => texts.addAll(pages);

  @override
  Future<int> showChoice(List<String> pages, List<String> labels) async =>
      choice;

  @override
  Future<bool> runBattle(String trainerId) async => true;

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
  void healParty() {}

  @override
  Future<void> warp(String mapId, int x, int y, String dir) async =>
      warps.add('$mapId:$x:$y:$dir');

  @override
  void playSfx(String asset) {}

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
    await Data.loadGen1();
    await Maps.loadGen1();
    await Scripts.loadGen1();
  });

  test('carrega scripts de efeito e o índice de vínculos', () {
    expect(Scripts.isLoaded, isTrue);
    expect(Scripts.bindings.length, 38);
    expect(Scripts.bindings['TEXT_ROUTE1_YOUNGSTER1'],
        'gen1_route1youngster1text');
    expect(Scripts.bindings['TEXT_ROCKETHIDEOUTELEVATOR'],
        'gen1_rockethideoutelevator');
    expect(Scripts.bindings['TEXT_SILPHCOELEVATOR_ELEVATOR'],
        'gen1_silphcoelevator');
    for (final scriptId in Scripts.bindings.values) {
      expect(Scripts.engine.get(scriptId), isNotNull, reason: scriptId);
    }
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
    for (final textId in Scripts.bindings.keys) {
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

  test('fósseis do Monte Lua: escolha única entre Cupular e Espiral', () async {
    final dome = Scripts.scriptForTextId('TEXT_MTMOONB2F_DOME_FOSSIL')!;
    final helix = Scripts.scriptForTextId('TEXT_MTMOONB2F_HELIX_FOSSIL')!;
    final host = _Host()..choice = 1;

    await Scripts.run(dome, host);
    expect(host.items['dome_fossil'], isNull);
    expect(host.flags, isNot(contains('event_got_fossil')));

    host.choice = 0;
    await Scripts.run(dome, host);
    expect(host.items['dome_fossil'], 1);
    expect(host.items['helix_fossil'], isNull);
    expect(host.flags, contains('event_got_fossil'));

    await Scripts.run(helix, host);
    expect(host.items['helix_fossil'], isNull);
    expect(host.texts.last, contains('já escolheu'));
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
    expect(host.flags, contains('event_got_hitmon'));

    await Scripts.run(chan, host);
    expect(host.creatures, ['hitmonlee:30']);

    final lapras = Scripts.scriptForTextId('TEXT_SILPHCO7F_SILPH_WORKER_M1')!;
    final silph = _Host();
    await Scripts.run(lapras, silph);
    expect(silph.creatures, ['lapras:25']);
    expect(silph.flags, contains('event_got_lapras'));
    await Scripts.run(lapras, silph);
    expect(silph.creatures, ['lapras:25']);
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
    for (var floor = 1; floor <= 11; floor++) {
      final host = _Host()..choice = floor - 1;
      await Scripts.run(script, host);
      expect(host.texts.first, contains('andar'));
      final map = floor == 11 ? 'silph_co_11f' : 'silph_co_${floor}f';
      final x = floor == 11 ? 13 : 20;
      expect(host.warps, ['$map:$x:0:down'], reason: '$floor');
    }
  });
}
