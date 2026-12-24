import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/oak_quest.dart';
import 'package:gpmon/game/script/script_engine.dart';
import 'package:gpmon/game/script/scripts.dart';
import 'package:gpmon/game/world_game.dart';
import 'package:gpmon/ui/starter_dex_overlay.dart';

class _RecordingBackend implements AudioBackend {
  final List<String> jingles = [];

  @override
  Future<void> init({required int sfxVoices}) async {}
  @override
  Future<void> preload(Iterable<String> assets) async {}
  @override
  Future<void> playBgm(String asset,
      {String? intro, required double volume, required bool loop}) async {}
  @override
  Future<void> stopBgm() async {}
  @override
  Future<void> pauseBgm() async {}
  @override
  Future<void> resumeBgm() async {}
  @override
  Future<void> setBgmVolume(double value) async {}
  @override
  Future<void> fadeBgmTo(double value, int milliseconds) async {}
  @override
  Future<void> playSfx(int voice, String asset,
      {required double volume, required bool loop}) async {}
  @override
  Future<void> stopSfx(int voice) async {}
  @override
  Future<void> stopAllSfx() async {}
  @override
  Future<void> playJingle(String asset, {required double volume}) async =>
      jingles.add(asset);
  @override
  Future<void> stopJingle() async {}
  @override
  Future<void> dispose() async {}
}

Future<RpgGame> _boot(WidgetTester tester, GameController ctrl) async {
  final game = RpgGame(ctrl);
  ctrl.game = game;
  for (final id in const [
    'dialog',
    'battle',
    'pause',
    'hint',
    'encounter',
    'starter_dex',
  ]) {
    game.overlays.addEntry(id, (_, __) => const SizedBox.shrink());
  }
  game.onGameResize(Vector2(160, 144));
  await tester.runAsync(game.onLoad);
  await tester.pump();
  return game;
}

GameController _controller({bool asked = true}) {
  final c = GameController()..newGame();
  c.state
    ..mapId = 'oaks_lab'
    ..x = 6
    ..y = 4
    ..dir = Dir.up.index
    ..money = 1000
    ..flags.addAll([
      'intro',
      'followed_oak_into_lab',
      'oak_appeared_in_pallet',
      'oak_lab_intro_done',
      if (asked) oakAskedToChooseMonFlag,
    ]);
  return c;
}

NpcDef _ball(MapDef map, int starterIndex) => map.npcs.singleWhere(
      (n) => n.role.name == 'pokeball' && n.starterIndex == starterIndex,
    );

Future<void> _drive(
  WidgetTester tester,
  GameController ctrl, {
  int yesNoChoice = 0,
  bool battleWin = true,
  List<String>? texts,
  void Function()? beforeFinishBattle,
}) async {
  for (var step = 0; step < 240; step++) {
    await tester.pump(const Duration(milliseconds: 60));
    ctrl.game?.update(0.06);
    if (ctrl.starterDexSpecies != null) {
      ctrl.closeStarterDex();
      await tester.pump();
      continue;
    }
    if (ctrl.dialog != null) {
      final d = ctrl.dialog!;
      texts?.addAll(d.pages);
      if (d.choices.isNotEmpty) {
        final isConfirm =
            d.choices.contains('SIM') && d.choices.contains('NÃO');
        ctrl.closeDialog(isConfirm ? yesNoChoice : 1);
      } else {
        ctrl.closeDialog(0);
      }
      await tester.pump();
      continue;
    }
    if (ctrl.battle != null) {
      beforeFinishBattle?.call();
      ctrl.finishBattle(battleWin ? BattleResult.win : BattleResult.lose);
      await tester.pump();
      continue;
    }
    if (!ctrl.scriptRunning) return;
  }
  fail('script do inicial não terminou');
}

void _expectNoLegacyMenu(List<ScriptCommand> commands) {
  for (final c in commands) {
    if (c.cmd == 'choice') {
      final labels = c.options.map((o) => o.label).toSet();
      expect(
        labels.containsAll({'BULBASAUR', 'CHARMANDER', 'SQUIRTLE'}),
        isFalse,
        reason: 'menu legado de iniciais ainda existe',
      );
    }
    _expectNoLegacyMenu(c.thenCommands);
    _expectNoLegacyMenu(c.elseCommands);
    for (final o in c.options) {
      _expectNoLegacyMenu(o.commands);
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _RecordingBackend audio;

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await Scripts.load();
    audio = _RecordingBackend();
    await AudioService.instance.init(
      backend: audio,
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  setUp(() => audio.jingles.clear());

  test('não existe mais lista legada de iniciais nos scripts do laboratório',
      () {
    final lab = Maps.get('oaks_lab');
    for (final npc in lab.npcs) {
      final scriptId = Scripts.scriptForTextId(
        npc.properties['textId']?.toString(),
      );
      final script = scriptId == null ? null : Scripts.engine.get(scriptId);
      if (script != null) _expectNoLegacyMenu(script.commands);
    }
    for (final id in const [
      'gen1_oakslaboak1',
      'gen1_oakslabcharmanderpokeball',
      'gen1_oakslabsquirtlepokeball',
      'gen1_oakslabbulbasaurpokeball',
    ]) {
      _expectNoLegacyMenu(Scripts.engine.get(id)!.commands);
    }
  });

  testWidgets('A na bola antes de Oak pedir mostra só o texto das Poké Bolas',
      (tester) async {
    final c = _controller(asked: false);
    addTearDown(c.dispose);
    await _boot(tester, c);
    final map = Maps.get('oaks_lab');
    final ball = _ball(map, 1);
    expect(ball.role.name, 'pokeball');
    expect(ball.sprite, 'poke_ball');

    final texts = <String>[];
    c.interactNpc(ball);
    await _drive(tester, c, texts: texts);

    expect(texts.join('\n'), contains('BOLAs'));
    expect(texts.join('\n'), contains('contém Pokémon'));
    expect(c.state.team, isEmpty);
    expect(c.state.flags, isNot(contains('starter')));
    expect(npcHiddenByStory(ball, c.state.flags), isFalse);
  });

  testWidgets('A depois mostra ficha, SIM/NÃO e NÃO volta sem consumir',
      (tester) async {
    final c = _controller();
    addTearDown(c.dispose);
    await _boot(tester, c);
    final map = Maps.get('oaks_lab');
    final ball = _ball(map, 1);

    c.interactNpc(ball);
    await tester.pump(const Duration(milliseconds: 20));
    expect(c.starterDexSpecies, 'charmander');
    expect(c.screens.top.name, 'starterDex');

    c.closeStarterDex();
    await tester.pump(const Duration(milliseconds: 200));

    expect(c.dialog, isNotNull);
    expect(c.dialog!.choices, ['SIM', 'NÃO']);
    expect(c.dialog!.pages.join('\n'), contains('CHARMANDER'));
    c.closeDialog(1);
    await _drive(tester, c, yesNoChoice: 1);

    expect(c.state.team, isEmpty);
    expect(c.state.flags, isNot(contains('starter')));
    expect(c.state.flags, isNot(contains('got_starter')));
    expect(npcHiddenByStory(ball, c.state.flags), isFalse);
  });

  testWidgets('StarterDex mostra sprite, número, nome, categoria e medidas',
      (tester) async {
    final c = GameController();
    addTearDown(c.dispose);
    final sp = Data.species['charmander']!;
    final done = c.showStarterDex('charmander');
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: StarterDexOverlay(ctrl: c, species: 'charmander'),
      ),
    ));
    await tester.pump();

    expect(find.textContaining('№${sp.dexName}'), findsOneWidget);
    expect(find.textContaining(sp.name.toUpperCase()), findsWidgets);
    expect(find.textContaining(sp.category), findsOneWidget);
    expect(find.textContaining(sp.height.toStringAsFixed(1)), findsOneWidget);
    expect(find.textContaining(sp.weight.toStringAsFixed(1)), findsOneWidget);

    c.input.down(Btn.a);
    await tester.pump();
    await done;
    expect(c.starterDexSpecies, isNull);
  });

  for (final entry in const {
    'charmander': ('squirtle', 1),
    'squirtle': ('bulbasaur', 2),
    'bulbasaur': ('charmander', 3),
  }.entries) {
    final species = entry.key;
    final (counter, starterIndex) = entry.value;

    testWidgets('SIM entrega $species nível 5 e rival escolhe $counter',
        (tester) async {
      final c = _controller();
      addTearDown(c.dispose);
      await _boot(tester, c);
      final ball = Maps.get('oaks_lab')
          .npcs
          .singleWhere((n) => n.starterIndex == starterIndex);
      final texts = <String>[];
      String? rivalSpecies;

      c.interactNpc(ball);
      await _drive(
        tester,
        c,
        texts: texts,
        beforeFinishBattle: () {
          rivalSpecies = c.battle!.enemyTeam.first.speciesId;
          expect(rivalSpecies, Data.rivalPickFor(species));
        },
      );

      expect(rivalSpecies, counter);
      expect(c.state.team, hasLength(1));
      final mon = c.state.team.single;
      expect(mon.speciesId, species);
      expect(mon.level, 5);
      expect(
          c.state.flags,
          containsAll([
            'starter',
            'starter:$species',
            'got_starter',
            'event_oak_asked_to_choose_mon',
            'event_battled_rival_in_oaks_lab',
            'beat:trainer_oaks_lab_4_3',
          ]));
      expect(
        audio.jingles.any((a) => a.contains('jingle_key')),
        isTrue,
        reason: 'deve tocar jingle_key',
      );
      expect(texts.join('\n'), contains('energético'));
      expect(texts.join('\n'), contains('recebeu'));
      expect(
        npcHiddenByStory(ball, c.state.flags),
        isTrue,
        reason: 'bola escolhida deve sumir',
      );
      final balls = Maps.get('oaks_lab')
          .npcs
          .where((n) => n.role.name == 'pokeball')
          .toList();
      expect(
        balls.where((b) => !npcHiddenByStory(b, c.state.flags)).length,
        1,
        reason: 'só a terceira bola fica visível',
      );
    });
  }

  testWidgets('depois de escolher, outra bola só diz que é o último POKéMON',
      (tester) async {
    final c = _controller();
    addTearDown(c.dispose);
    await _boot(tester, c);
    c.state.flags.addAll(['starter', 'starter:charmander', 'got_starter']);
    final ball = _ball(Maps.get('oaks_lab'), 3);
    expect(npcHiddenByStory(ball, c.state.flags), isFalse);

    final texts = <String>[];
    c.interactNpc(ball);
    await _drive(tester, c, texts: texts);

    expect(texts.join('\n'), contains('último'));
    expect(texts.join('\n'), contains('POKéMON'));
    expect(c.state.team, isEmpty);
    expect(c.state.flags, isNot(contains('starter:bulbasaur')));
    expect(audio.jingles, isNot(contains('jingle_key')));
  });

  testWidgets('derrota para o rival depois do inicial não causa blackout',
      (tester) async {
    final c = _controller();
    addTearDown(c.dispose);
    await _boot(tester, c);
    final ball = _ball(Maps.get('oaks_lab'), 1);
    final texts = <String>[];

    c.interactNpc(ball);
    await _drive(
      tester,
      c,
      battleWin: false,
      texts: texts,
      beforeFinishBattle: () => c.state.team.first.hp = 0,
    );

    expect(c.blackoutActive, isFalse);
    expect(c.state.mapId, 'oaks_lab');
    expect(c.state.money, 1000);
    expect(c.state.team, hasLength(1));
    expect(c.state.team.single.speciesId, 'charmander');
    expect(c.state.team.single.hp, 0);
    expect(c.state.flags, containsAll(['starter', 'starter:charmander']));
    expect(
      c.state.flags,
      isNot(contains('event_battled_rival_in_oaks_lab')),
    );
    expect(texts.join('\n'), contains(c.state.rivalName));
    expect(texts.join('\n'), contains('Hunf'));
  });
}
