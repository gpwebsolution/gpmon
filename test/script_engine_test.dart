import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/script/script_engine.dart';

class _Host implements ScriptHost {
  final int badges;
  final List<String> texts = [];

  _Host(this.badges);

  @override
  Future<void> showText(List<String> pages) async => texts.addAll(pages);

  @override
  Future<int> showChoice(List<String> pages, List<String> labels) async => 0;

  @override
  Future<bool> runBattle(String trainerId) async => true;

  @override
  void setFlag(String flag) {}

  @override
  void clearFlag(String flag) {}

  @override
  bool hasFlag(String flag) => false;

  @override
  int get badgeCount => badges;

  @override
  void giveItem(String itemId, int count) {}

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

ScriptDef _gate() => ScriptDef('gate', [
      ScriptCommand(
        'ifBadge',
        {'count': 2},
        thenCommands: [
          ScriptCommand('text', {
            'text': ['liberado']
          }),
        ],
        elseCommands: [
          ScriptCommand('text', {
            'text': ['bloqueado']
          }),
        ],
      ),
    ]);

void main() {
  test('ifBadge bloqueia abaixo do requisito e libera no requisito', () async {
    final engine = ScriptEngine({'gate': _gate()});
    final blocked = _Host(1);
    await engine.run('gate', blocked);
    expect(blocked.texts, ['bloqueado']);

    final allowed = _Host(2);
    await engine.run('gate', allowed);
    expect(allowed.texts, ['liberado']);
  });

  test('ifBadge valida a faixa de insígnias', () async {
    final engine = ScriptEngine({
      'bad': ScriptDef('bad', [
        ScriptCommand('ifBadge', {'count': 9}),
      ]),
    });
    await expectLater(engine.run('bad', _Host(0)), throwsA(anything));
  });
}
