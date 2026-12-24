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

  /// Respostas da confirmação SIM/NÃO (0 = SIM), consumidas em ordem.
  final List<int> confirmAnswers = [];
  final List<String?> portraits = [];
  int choiceCalls = 0;

  _Host(this.badges);

  @override
  Future<int> showChoiceWith(List<String> pages, List<String> labels,
      {String? portrait}) async {
    texts.addAll(pages);
    portraits.add(portrait);
    return confirmAnswers.isEmpty ? 0 : confirmAnswers.removeAt(0);
  }

  @override
  Future<void> showText(List<String> pages) async => texts.addAll(pages);

  @override
  Future<int> showChoice(List<String> pages, List<String> labels) async {
    choices.addAll(labels);
    choiceCalls++;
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

class _SpecialHost extends _Host
    implements
        CryHost,
        FacingHost,
        RandomHost,
        BadgeBitHost,
        DexCountHost,
        DexAtHost,
        TextIdHost,
        BadgeMenuHost,
        DiplomaHost,
        JingleHost,
        NpcFaceHost,
        StarterDexHost,
        YesNoHost {
  _SpecialHost(super.badges);

  final List<String> cries = [];
  final List<int> badgeBits = [];
  final List<String> jingles = [];
  final List<String> faced = [];
  final List<String> starterDex = [];
  final List<String> dexAt = [];
  final List<int> randomAnswers = [];
  final List<Map<String, Object>> badgeMenus = [];
  int randomCalls = 0;
  int diplomas = 0;
  int dexCount = 0;
  String facing = 'down';
  String textId = '';
  bool yesNoAnswer = true;

  @override
  Future<void> playCry(String species) async => cries.add(species);

  @override
  String get playerFacing => facing;

  @override
  int nextRandomByte() => randomAnswers[randomCalls++];

  @override
  bool hasBadgeBit(int bit) {
    badgeBits.add(bit);
    return badgeCount > bit;
  }

  @override
  int get dexOwnedCount => dexCount;

  @override
  Future<void> openDexAt(String species) async {
    dexAt.add(species);
    dexOpened = true;
  }

  @override
  String get currentTextId => textId;

  @override
  Future<void> showBadgeMenu({
    required List<String> intro,
    required List<String> prompt,
    required List<String> labels,
    required List<List<String>> descriptions,
    required List<String> farewell,
  }) async {
    badgeMenus.add({
      'intro': intro,
      'prompt': prompt,
      'labels': labels,
      'descriptions': descriptions,
      'farewell': farewell,
    });
  }

  @override
  Future<void> showDiploma() async => diplomas++;

  @override
  void playJingle(String asset) => jingles.add(asset);

  @override
  void faceNpc(String npcId, String dir) => faced.add('$npcId:$dir');

  @override
  Future<void> showStarterDex(String species) async => starterDex.add(species);

  @override
  Future<bool> showYesNo(List<String> pages, List<String> labels) async {
    texts.addAll(pages);
    return yesNoAnswer;
  }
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

  test('confirmação NÃO volta à lista; SIM executa a opção', () async {
    const script = ScriptCommand('choice', {
      'text': ['Escolha'],
    }, options: [
      ScriptChoice(
        'A',
        [
          ScriptCommand('setFlag', {'flag': 'picked_a'}),
        ],
        confirm: ['Quer a A?'],
        portrait: 'bulbasaur',
      ),
    ]);
    final host = _Host(0)..confirmAnswers.addAll([1, 0]);
    final engine = ScriptEngine({
      't': const ScriptDef('t', [script])
    });
    await engine.run('t', host);
    expect(host.choiceCalls, 2, reason: 'NÃO reabre a lista de opções');
    expect(host.portraits, ['bulbasaur', 'bulbasaur']);
    expect(host.flags, contains('picked_a'));
  });

  test('opção sem confirm executa direto', () async {
    const script = ScriptCommand('choice', {
      'text': ['Escolha'],
    }, options: [
      ScriptChoice('A', [
        ScriptCommand('setFlag', {'flag': 'direct'}),
      ]),
    ]);
    final host = _Host(0);
    final engine = ScriptEngine({
      't': const ScriptDef('t', [script])
    });
    await engine.run('t', host);
    expect(host.choiceCalls, 1);
    expect(host.portraits, isEmpty);
    expect(host.flags, contains('direct'));
  });

  test('ifRandom reutiliza o byte na cascata e reinicia por execução',
      () async {
    final engine = ScriptEngine({
      'rand': ScriptDef('rand', [
        ScriptCommand('ifRandom', {
          'op': 'ge',
          'value': 180,
        }, thenCommands: [
          ScriptCommand('text', {
            'text': ['alto']
          }),
        ], elseCommands: [
          ScriptCommand('ifRandom', {
            'op': 'ge',
            'value': 120,
          }, thenCommands: [
            ScriptCommand('text', {
              'text': ['meio']
            }),
          ], elseCommands: [
            ScriptCommand('text', {
              'text': ['baixo']
            }),
          ]),
        ]),
      ]),
    });

    final host = _SpecialHost(0)..randomAnswers.addAll([150, 50]);
    await engine.run('rand', host);
    expect(host.texts, ['meio']);
    expect(host.randomCalls, 1, reason: 'cascata usa o mesmo byte');

    await engine.run('rand', host);
    expect(host.texts, ['meio', 'baixo']);
    expect(host.randomCalls, 2, reason: 'nova execução sorteia outro byte');

    final bitEngine = ScriptEngine({
      'bit': ScriptDef('bit', [
        ScriptCommand('ifRandom', {
          'op': 'bit',
          'value': 7,
        }, thenCommands: [
          ScriptCommand('text', {
            'text': ['bit ligado']
          }),
        ], elseCommands: [
          ScriptCommand('text', {
            'text': ['bit apagado']
          }),
        ]),
        ScriptCommand('ifRandom', {
          'op': 'lt',
          'value': 10,
        }, thenCommands: [
          ScriptCommand('text', {
            'text': ['menor']
          }),
        ], elseCommands: [
          ScriptCommand('text', {
            'text': ['maior']
          }),
        ]),
      ]),
    });
    final bitHost = _SpecialHost(0)..randomAnswers.add(0x80);
    await bitEngine.run('bit', bitHost);
    expect(bitHost.texts, contains('bit ligado'));
    expect(bitHost.texts, contains('maior'));
  });

  test('ifBadgeBit, ifFacing, face, cry, playJingle e starterDex', () async {
    final engine = ScriptEngine({
      'spec': ScriptDef('spec', [
        ScriptCommand('ifBadgeBit', {
          'bit': 2,
        }, thenCommands: [
          ScriptCommand('cry', {'species': 'marowak'}),
          ScriptCommand('playJingle', {'asset': 'jingle_key'}),
          ScriptCommand('starterDex', {'species': 'charmander'}),
          ScriptCommand('face', {
            'npc': 'TEXT_OAKSLAB_OAK1',
            'dir': 'down',
          }),
          ScriptCommand('face', {
            'npc': 'TEXT_OAKSLAB_RIVAL',
            'dir': 'right',
          }),
        ], elseCommands: [
          ScriptCommand('text', {
            'text': ['sem insígnia']
          }),
        ]),
        ScriptCommand('ifFacing', {
          'dir': 'up',
        }, thenCommands: [
          ScriptCommand('text', {
            'text': ['olhando para cima']
          }),
        ], elseCommands: [
          ScriptCommand('text', {
            'text': ['outra direção']
          }),
        ]),
      ]),
    });

    final host = _SpecialHost(4)
      ..facing = 'up'
      ..textId = 'TEXT_TESTE';
    await engine.run('spec', host);
    expect(host.badgeBits, [2]);
    expect(host.cries, ['marowak']);
    expect(host.jingles, ['jingle_key']);
    expect(host.starterDex, ['charmander']);
    expect(host.faced, ['TEXT_OAKSLAB_OAK1:down', 'TEXT_OAKSLAB_RIVAL:right']);
    expect(host.texts, ['olhando para cima']);

    final blocked = _SpecialHost(0);
    await engine.run('spec', blocked);
    expect(blocked.texts, ['sem insígnia', 'outra direção']);
    expect(blocked.cries, isEmpty);
  });

  test('ifDexOwned, dex por espécie, ifTextId, diploma e yesNo', () async {
    final engine = ScriptEngine({
      'dex': ScriptDef('dex', [
        ScriptCommand('ifDexOwned', {
          'count': 150,
        }, thenCommands: [
          ScriptCommand('diploma', {}),
          ScriptCommand('dex', {'species': 'omanyte'}),
        ], elseCommands: [
          ScriptCommand('dex', {}),
        ]),
        ScriptCommand('ifTextId', {
          'textId': 'TEXT_WARDENSHOUSE_DISPLAY_LEFT',
        }, thenCommands: [
          ScriptCommand('text', {
            'text': ['vitrine esquerda']
          }),
        ], elseCommands: [
          ScriptCommand('text', {
            'text': ['outra vitrine']
          }),
        ]),
        ScriptCommand('yesNo', {
          'text': ['confirma?'],
          'labels': ['SIM', 'NÃO'],
        }, thenCommands: [
          ScriptCommand('text', {
            'text': ['sim']
          }),
        ], elseCommands: [
          ScriptCommand('text', {
            'text': ['não']
          }),
        ]),
      ]),
    });

    final full = _SpecialHost(0)
      ..dexCount = 150
      ..textId = 'TEXT_WARDENSHOUSE_DISPLAY_LEFT'
      ..yesNoAnswer = true;
    await engine.run('dex', full);
    expect(full.diplomas, 1);
    expect(full.dexAt, ['omanyte']);
    expect(full.texts, contains('vitrine esquerda'));
    expect(full.texts, contains('sim'));

    final empty = _SpecialHost(0)..yesNoAnswer = false;
    await engine.run('dex', empty);
    expect(empty.diplomas, 0);
    expect(empty.dexOpened, isTrue);
    expect(empty.dexAt, isEmpty);
    expect(empty.texts, contains('outra vitrine'));
    expect(empty.texts, contains('não'));
  });

  test('badgeMenu entrega listas e descrições ao host', () async {
    final engine = ScriptEngine({
      'menu': ScriptDef('menu', [
        ScriptCommand('badgeMenu', {
          'intro': ['introdução'],
          'prompt': ['insígnias'],
          'labels': ['ROCK', 'CASCADE'],
          'descriptions': [
            ['pedra', 'de pedra'],
            ['cascata'],
          ],
          'farewell': ['tchau'],
        }),
      ]),
    });
    final host = _SpecialHost(0);
    await engine.run('menu', host);
    expect(host.badgeMenus, hasLength(1));
    final menu = host.badgeMenus.single;
    expect(menu['intro'], ['introdução']);
    expect(menu['prompt'], ['insígnias']);
    expect(menu['labels'], ['ROCK', 'CASCADE']);
    expect(menu['descriptions'], [
      ['pedra', 'de pedra'],
      ['cascata'],
    ]);
    expect(menu['farewell'], ['tchau']);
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
