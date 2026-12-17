import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/script/script_engine.dart';
import 'package:gpmon/game/script/scripts.dart';
import 'package:gpmon/game/world_game.dart';

class _Host implements ScriptHost {
  final Set<String> flags = {};
  final List<String> texts = [];
  final List<String> items = [];

  @override
  Future<void> showText(List<String> pages) async => texts.addAll(pages);

  @override
  Future<int> showChoice(List<String> pages, List<String> labels) async => 0;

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
  int itemCount(String itemId) => 0;

  @override
  bool hasSpecies(String speciesId) => false;

  @override
  void giveItem(String itemId, int count) => items.add('$itemId:$count');

  @override
  bool takeItem(String itemId, int count) => false;

  @override
  bool takeSpecies(String speciesId) => false;

  @override
  void giveCreature(String species, int level) {}

  @override
  void giveMoney(int amount) {}

  @override
  int get moneyCount => 0;

  @override
  void takeMoney(int amount) {}

  @override
  void healParty() {}

  @override
  Future<void> warp(String mapId, int x, int y, String dir) async {}

  @override
  void playSfx(String asset) {}

  @override
  void playBgm(String asset) {}

  @override
  void emote(String npcId, String emote) {}

  @override
  void openShop(String shopId) {}

  @override
  void openPc() {}

  @override
  void openDex() {}

  @override
  Future<void> fade(bool out) async {}
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  test('Surf libera a água e habilita encontros aquáticos', () {
    expect(canWalkOnWater({}), isFalse);
    expect(canWalkOnWater({surfFlag}), isTrue);
    expect(
      encounterTile(tallGrass: false, water: true, cave: false, flags: {}),
      isFalse,
    );
    expect(
      encounterTile(
        tallGrass: false,
        water: true,
        cave: false,
        flags: {surfFlag},
      ),
      isTrue,
    );
    expect(
      encounterTile(tallGrass: false, water: false, cave: true, flags: {}),
      isTrue,
    );
    expect(
      encounterTile(tallGrass: true, water: false, cave: false, flags: {}),
      isTrue,
    );
  });

  test('rota marítima e cavernas estão conectadas', () {
    expect(
      Maps.all.keys,
      containsAll(['sea_route', 'cave1', 'cave1_deep']),
    );
    final town3 = Maps.get('town3');
    expect(town3.warpAt(17, 13)?.toMap, 'sea_route');
    expect(town3.isWater(17, 13), isTrue);

    final sea = Maps.get('sea_route');
    expect(sea.warpAt(2, 6)?.toMap, 'town3');
    expect(sea.warpAt(15, 8)?.toMap, 'cave1');
    expect(sea.isWater(7, 7), isTrue);

    final cave = Maps.get('cave1');
    expect(cave.warpAt(5, 11)?.toMap, 'sea_route');
    expect(cave.warpAt(7, 3)?.toMap, 'cave1_deep');
    expect(cave.warpAt(7, 3)?.requires, 'cave_open');

    final deep = Maps.get('cave1_deep');
    expect(deep.warpAt(7, 11)?.toMap, 'cave1');
    expect(cave.triggers, isNotEmpty);
  });

  test('pescador ensina Surf uma única vez', () async {
    final host = _Host();
    await Scripts.engine.run('npc_pescador', host);
    expect(host.flags, contains('surf'));
    final pages = host.texts.length;
    await Scripts.engine.run('npc_pescador', host);
    expect(host.flags, contains('surf'));
    expect(host.texts.length, greaterThan(pages - 1));
  });

  test('placa da caverna abre a passagem', () async {
    final host = _Host();
    await Scripts.engine.run('cave_plate', host);
    expect(host.flags, contains('cave_open'));
  });

  test('recompensa do fundo da caverna é única', () async {
    final host = _Host();
    await Scripts.engine.run('cave_reward', host);
    expect(host.items, ['water_stone:1']);
    expect(host.flags, contains('cave_reward'));
    await Scripts.engine.run('cave_reward', host);
    expect(host.items, ['water_stone:1']);
  });
}
