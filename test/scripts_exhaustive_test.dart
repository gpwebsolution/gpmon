import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/script/script_engine.dart';
import 'package:gpmon/game/script/scripts.dart';

class _ExhaustiveHost implements ScriptHost {
  _ExhaustiveHost({
    required this.allFlags,
    required this.allItems,
    required this.allSpecies,
    required this.battleWin,
    required this.choice,
    required this.money,
    required this.badges,
  });

  final bool allFlags;
  final bool allItems;
  final bool allSpecies;
  final bool battleWin;
  final int choice;
  final int money;
  final int badges;

  final Set<String> flags = {};
  final Map<String, int> items = {};
  final List<String> texts = [];
  final List<String> warps = [];
  final List<String> battles = [];
  final List<String> shops = [];
  final List<String> creatures = [];
  final List<String> sfx = [];
  final List<String> bgm = [];
  final List<String> emotes = [];
  int heals = 0;
  int fades = 0;
  int choices = 0;
  int pcs = 0;
  int dexes = 0;

  @override
  Future<void> showText(List<String> pages) async {
    texts.addAll(pages);
  }

  @override
  Future<int> showChoice(List<String> pages, List<String> labels) async {
    choices++;
    return choice;
  }

  @override
  Future<int> showChoiceWith(List<String> pages, List<String> labels,
      {String? portrait}) async {
    choices++;
    return 0;
  }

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
  bool hasFlag(String flag) => allFlags || flags.contains(flag);

  @override
  int get badgeCount => badges;

  @override
  int itemCount(String itemId) => allItems ? 99 : (items[itemId] ?? 0);

  @override
  bool hasSpecies(String speciesId) => allSpecies;

  @override
  void giveItem(String itemId, int count) =>
      items[itemId] = (items[itemId] ?? 0) + count;

  @override
  bool takeItem(String itemId, int count) {
    final have = itemCount(itemId);
    if (have < count) return false;
    if (!allItems) items[itemId] = have - count;
    return true;
  }

  @override
  bool takeSpecies(String speciesId) => allSpecies;

  @override
  void giveCreature(String species, int level) =>
      creatures.add('$species:$level');

  @override
  void giveMoney(int amount) {}

  @override
  int get moneyCount => money;

  @override
  void takeMoney(int amount) {}

  @override
  void healParty() => heals++;

  @override
  Future<void> warp(String mapId, int x, int y, String dir) async =>
      warps.add('$mapId:$x:$y:$dir');

  @override
  void playSfx(String asset) => sfx.add(asset);

  @override
  void playBgm(String asset) => bgm.add(asset);

  @override
  void emote(String npcId, String emote) => emotes.add('$npcId:$emote');

  @override
  void openShop(String shopId) => shops.add(shopId);

  @override
  void openPc() => pcs++;

  @override
  void openDex() => dexes++;

  @override
  Future<void> fade(bool out) async => fades++;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  test('todos os scripts executam em todos os ramos sem erro', () async {
    final engine = Scripts.engine;
    var runs = 0;
    for (final id in engine.scripts.keys) {
      for (final allFlags in [false, true]) {
        for (final allItems in [false, true]) {
          for (final allSpecies in [false, true]) {
            for (final battleWin in [false, true]) {
              for (final choice in [-1, 0, 1, 2]) {
                for (final state in [
                  (money: 0, badges: 0),
                  (money: 999999, badges: 8),
                ]) {
                  final host = _ExhaustiveHost(
                    allFlags: allFlags,
                    allItems: allItems,
                    allSpecies: allSpecies,
                    battleWin: battleWin,
                    choice: choice,
                    money: state.money,
                    badges: state.badges,
                  );
                  await engine.run(id, host);
                  runs++;
                  for (final warp in host.warps) {
                    final parts = warp.split(':');
                    final map = Maps.all[parts[0]];
                    expect(map, isNotNull, reason: '$id -> $warp');
                    final loaded = map!;
                    final x = int.parse(parts[1]);
                    final y = int.parse(parts[2]);
                    expect(x >= 0 && x < loaded.width, isTrue,
                        reason: '$id -> $warp');
                    expect(y >= 0 && y < loaded.height, isTrue,
                        reason: '$id -> $warp');
                    expect(loaded.collision[y * loaded.width + x], 0,
                        reason: '$id -> $warp em tile bloqueado');
                  }
                  for (final shop in host.shops) {
                    expect(Data.shops.containsKey(shop), isTrue,
                        reason: '$id -> loja $shop');
                  }
                }
              }
            }
          }
        }
      }
    }
    expect(runs, greaterThan(0));
  });
}
