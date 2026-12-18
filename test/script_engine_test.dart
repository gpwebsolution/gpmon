import 'package:flutter/services.dart' show AssetBundle, ByteData;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/script/script_engine.dart';

class _Host implements ScriptHost {
  final int badges;
  final List<String> texts = [];
  final Map<String, int> items = {};
  final Set<String> species = {};
  final Set<String> flags = {};
  final List<String> battles = [];
  final List<String> warps = [];
  final List<String> sfx = [];
  final List<String> bgm = [];
  final List<String> emotes = [];
  final List<String> shops = [];
  final List<bool> fades = [];
  final List<String> choices = [];
  final List<String> creatures = [];
  int money = 0;
  int heals = 0;
  bool pcOpened = false;
  bool dexOpened = false;
  int choiceIndex = 0;

  _Host(this.badges);

  @override
  Future<void> showText(List<String> pages) async => texts.addAll(pages);

  @override
  Future<int> showChoice(List<String> pages, List<String> labels) async {
    choices.addAll(labels);
    return choiceIndex;
  }

  @override
  Future<bool> runBattle(String trainerId) async {
    battles.add(trainerId);
    return true;
  }

  @override
  void setFlag(String flag) => flags.add(flag);

  @override
  void clearFlag(String flag) => flags.remove(flag);

  @override
  bool hasFlag(String flag) => flags.contains(flag);

  @override
  int get badgeCount => badges;

  @override
  int itemCount(String itemId) => items[itemId] ?? 0;

  @override
  bool hasSpecies(String speciesId) => species.contains(speciesId);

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
  bool takeSpecies(String speciesId) => species.remove(speciesId);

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
  void playBgm(String asset) => bgm.add(asset);

  @override
  void emote(String npcId, String emote) => emotes.add('$npcId:$emote');

  @override
  void openShop(String shopId) => shops.add(shopId);

  @override
  void openPc() => pcOpened = true;

  @override
  void openDex() => dexOpened = true;

  @override
  Future<void> fade(bool out) async => fades.add(out);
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

  test('ifItem/takeItem consomem o inventário', () async {
    final engine = ScriptEngine({
      'item': ScriptDef('item', [
        ScriptCommand('ifItem', {
          'item': 'pocao',
          'count': 1
        }, thenCommands: [
          ScriptCommand('text', {
            'text': ['tem']
          }),
          ScriptCommand('takeItem', {'item': 'pocao', 'count': 1}),
        ], elseCommands: [
          ScriptCommand('text', {
            'text': ['falta']
          }),
        ]),
      ]),
    });
    final host = _Host(0)..items['pocao'] = 1;
    await engine.run('item', host);
    expect(host.texts, ['tem']);
    expect(host.itemCount('pocao'), 0);

    final empty = _Host(0);
    await engine.run('item', empty);
    expect(empty.texts, ['falta']);
  });

  test('ifSpecies/takeSpecies operam a equipe e caixas', () async {
    final engine = ScriptEngine({
      'species': ScriptDef('species', [
        ScriptCommand('ifSpecies', {
          'species': 'squirtle'
        }, thenCommands: [
          ScriptCommand('text', {
            'text': ['tem']
          }),
          ScriptCommand('takeSpecies', {'species': 'squirtle'}),
        ], elseCommands: [
          ScriptCommand('text', {
            'text': ['falta']
          }),
        ]),
      ]),
    });
    final host = _Host(0)..species.add('squirtle');
    await engine.run('species', host);
    expect(host.texts, ['tem']);
    expect(host.hasSpecies('squirtle'), isFalse);
  });

  test('ifBadge valida a faixa de insígnias', () async {
    final engine = ScriptEngine({
      'bad': ScriptDef('bad', [
        ScriptCommand('ifBadge', {'count': 9}),
      ]),
    });
    await expectLater(engine.run('bad', _Host(0)), throwsA(anything));
  });

  test('text aceita string única e lista de páginas', () async {
    final engine = ScriptEngine({
      'txt': ScriptDef('txt', [
        ScriptCommand('text', {'text': 'uma página'}),
        ScriptCommand('text', {
          'text': ['p1', 'p2']
        }),
      ]),
    });
    final host = _Host(0);
    await engine.run('txt', host);
    expect(host.texts, ['uma página', 'p1', 'p2']);
  });

  test('choice escolhe a opção e respeita índice inválido', () async {
    final engine = ScriptEngine({
      'pick': ScriptDef('pick', [
        ScriptCommand('choice', {
          'text': ['escolha']
        }, options: [
          ScriptChoice('SIM', [
            ScriptCommand('text', {
              'text': ['ok']
            })
          ]),
          ScriptChoice('NÃO', [
            ScriptCommand('text', {
              'text': ['não']
            })
          ]),
        ]),
      ]),
    });
    final yes = _Host(0);
    await engine.run('pick', yes);
    expect(yes.choices, ['SIM', 'NÃO']);
    expect(yes.texts, ['ok']);

    final invalid = _Host(0)..choiceIndex = 5;
    expect(await engine.run('pick', invalid), isFalse);
  });

  test('setFlag/clearFlag/ifFlag alternam o ramo', () async {
    final engine = ScriptEngine({
      'flags': ScriptDef('flags', [
        ScriptCommand('ifFlag', {
          'flag': 'aberto'
        }, thenCommands: [
          ScriptCommand('text', {
            'text': ['aberto']
          }),
        ], elseCommands: [
          ScriptCommand('text', {
            'text': ['fechado']
          }),
          ScriptCommand('setFlag', {'flag': 'aberto'}),
        ]),
      ]),
    });
    final host = _Host(0);
    await engine.run('flags', host);
    expect(host.texts, ['fechado']);
    expect(host.flags, contains('aberto'));
    await engine.run('flags', host);
    expect(host.texts, ['fechado', 'aberto']);
    host.clearFlag('aberto');
    expect(host.hasFlag('aberto'), isFalse);
  });

  test('giveItem/giveCreature/giveMoney/heal atualizam o host', () async {
    final engine = ScriptEngine({
      'give': ScriptDef('give', [
        ScriptCommand('giveItem', {'item': 'pocao', 'count': '2'}),
        ScriptCommand('giveCreature', {'species': 'squirtle', 'level': 7}),
        ScriptCommand('giveMoney', {'amount': 500}),
        ScriptCommand('heal', {}),
      ]),
    });
    final host = _Host(0);
    await engine.run('give', host);
    expect(host.itemCount('pocao'), 2);
    expect(host.creatures, ['squirtle:7']);
    expect(host.money, 500);
    expect(host.heals, 1);
  });

  test('battle/warp/sfx/bgm/emote/shop/pc/dex/fade executam', () async {
    final engine = ScriptEngine({
      'world': ScriptDef('world', [
        ScriptCommand('battle', {'trainer': 'lider'}),
        ScriptCommand('warp', {'map': 'route1', 'x': 3, 'y': 4}),
        ScriptCommand('playSfx', {'asset': 'sfx_coin'}),
        ScriptCommand('playBgm', {'asset': 'bgm_world'}),
        ScriptCommand('emote', {'npc': 'mae', 'emote': '!'}),
        ScriptCommand('shop', {'id': 'village'}),
        ScriptCommand('pc', {}),
        ScriptCommand('dex', {}),
        ScriptCommand('fadeOut', {}),
        ScriptCommand('fadeIn', {}),
        ScriptCommand('wait', {'frames': 0}),
      ]),
    });
    final host = _Host(0);
    expect(await engine.run('world', host), isTrue);
    expect(host.battles, ['lider']);
    expect(host.warps, ['route1:3:4:down']);
    expect(host.sfx, ['sfx_coin']);
    expect(host.bgm, ['bgm_world']);
    expect(host.emotes, ['mae:!']);
    expect(host.shops, ['village']);
    expect(host.pcOpened, isTrue);
    expect(host.dexOpened, isTrue);
    expect(host.fades, [true, false]);
  });

  test('end interrompe a sequência', () async {
    final engine = ScriptEngine({
      'halt': ScriptDef('halt', [
        ScriptCommand('text', {
          'text': ['antes']
        }),
        ScriptCommand('end', {}),
        ScriptCommand('text', {
          'text': ['depois']
        }),
      ]),
    });
    final host = _Host(0);
    expect(await engine.run('halt', host), isFalse);
    expect(host.texts, ['antes']);
  });

  test('comando desconhecido e script inexistente falham', () async {
    final engine = ScriptEngine({
      'unknown': ScriptDef('unknown', [ScriptCommand('explode', {})]),
    });
    await expectLater(engine.run('unknown', _Host(0)), throwsA(anything));
    await expectLater(engine.run('missing', _Host(0)), throwsA(anything));
  });

  test('erros de argumento obrigatório são reportados', () async {
    for (final cmd in [
      'ifFlag',
      'ifItem',
      'ifSpecies',
      'takeItem',
      'takeSpecies',
      'giveItem',
      'giveCreature',
      'battle',
      'warp'
    ]) {
      final engine = ScriptEngine({
        'bad': ScriptDef('bad', [ScriptCommand(cmd, {})]),
      });
      await expectLater(engine.run('bad', _Host(0)), throwsA(anything),
          reason: cmd);
    }
  });

  test('ScriptLoader lê índice, ramos e escolhas', () async {
    final bundle = _FakeBundle({
      'assets/scripts/gen1/index.json': '["a","b"]',
      'assets/scripts/gen1/a.json': '''
        {"id":"a","commands":[
          {"cmd":"ifFlag","flag":"x","then":[{"cmd":"text","text":"t"}],
           "else":[{"cmd":"end"}]},
          {"cmd":"choice","text":["q"],"options":[
            {"label":"OK","commands":[{"cmd":"setFlag","flag":"y"}]}
          ]}
        ]}
      ''',
      'assets/scripts/gen1/b.json': '{"id":"b","commands":[{"cmd":"heal"}]}',
    });
    final scripts = await ScriptLoader(bundle: bundle).loadAll();
    expect(scripts.keys, containsAll(['a', 'b']));
    final a = scripts['a']!;
    expect(a.commands.first.thenCommands, hasLength(1));
    expect(a.commands.first.elseCommands, hasLength(1));
    expect(a.commands.last.options.first.label, 'OK');
  });

  test('ScriptLoader rejeita índice, comandos e opções inválidos', () async {
    Future<void> fails(Map<String, String> data) async {
      await expectLater(
          ScriptLoader(bundle: _FakeBundle(data)).loadAll(), throwsA(anything));
    }

    await fails({'assets/scripts/gen1/index.json': '{"id":"x"}'});
    await fails({
      'assets/scripts/gen1/index.json': '["a"]',
      'assets/scripts/gen1/a.json': '{"commands":"nope"}',
    });
    await fails({
      'assets/scripts/gen1/index.json': '["a"]',
      'assets/scripts/gen1/a.json': '{"commands":[{"cmd":"explode"}]}',
    });
    await fails({
      'assets/scripts/gen1/index.json': '["a"]',
      'assets/scripts/gen1/a.json': '{"commands":[{"cmd":"choice",'
          '"options":[42]}]}',
    });
  });
}

class _FakeBundle extends AssetBundle {
  _FakeBundle(this.data);

  final Map<String, String> data;

  @override
  Future<ByteData> load(String key) async {
    throw UnimplementedError(key);
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final value = data[key];
    if (value == null) throw UnimplementedError(key);
    return value;
  }
}
