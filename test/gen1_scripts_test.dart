import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/script/script_engine.dart';
import 'package:gpmon/game/script/scripts.dart';

class _Host implements ScriptHost {
  final Map<String, int> items = {};
  final Set<String> flags = {};
  final List<String> texts = [];
  int choice = 0;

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
  void giveCreature(String species, int level) {}

  @override
  void giveMoney(int amount) {}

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
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.loadGen1();
    await Maps.loadGen1();
    await Scripts.loadGen1();
  });

  test('carrega scripts de efeito e o índice de vínculos', () {
    expect(Scripts.isLoaded, isTrue);
    expect(Scripts.bindings.length, 25);
    expect(Scripts.bindings['TEXT_ROUTE1_YOUNGSTER1'],
        'gen1_route1youngster1text');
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
}
