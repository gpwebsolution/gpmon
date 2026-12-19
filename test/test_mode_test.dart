import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/game/save_storage.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/options_panel.dart';
import 'package:gpmon/ui/test_panel_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  setUp(() {
    Data.language = languagePt;
  });

  test('modo teste é opt-in e desligar não limpa a marca do save', () {
    final c = GameController();
    addTearDown(c.dispose);
    expect(c.testModeOption, isFalse);
    expect(c.testModeEnabled, isFalse);
    expect(c.state.testMode, isFalse);
    expect(c.testGenerateCreature('pikachu'), '');
    expect(c.state.team, isEmpty);

    c.toggleTestMode();
    expect(c.testModeOption, isTrue);
    expect(c.testModeEnabled, isTrue);
    expect(c.state.testMode, isTrue);

    c.toggleTestMode();
    expect(c.testModeOption, isFalse);
    expect(c.testModeEnabled, isFalse);
    expect(c.state.testMode, isTrue);
    expect(c.testGenerateCreature('pikachu'), '');
  });

  test('novo jogo herda a opção e marca testMode no save', () async {
    final previous = SaveService.storage;
    SaveService.storage = MemorySaveStorage();
    addTearDown(() => SaveService.storage = previous);

    final off = GameController()..newGame();
    addTearDown(off.dispose);
    expect(off.state.testMode, isFalse);
    off.toggleTestMode();
    off.newGame();
    expect(off.state.testMode, isTrue);
    expect(off.state.options['testMode'], isTrue);
    expect(await SaveService.save(off.state, slot: 0), isTrue);
    final info = await SaveService.slotInfo(0);
    expect(info!.testMode, isTrue);
    final raw = await SaveService.storage.read('gpmon_save_v2_slot0');
    final state = (jsonDecode(raw!) as Map)['state'] as Map;
    expect(state['testMode'], isTrue);

    final loaded = await SaveService.load(slot: 0);
    expect(loaded!.testMode, isTrue);
    expect(loaded.options['testMode'], isTrue);
  });

  test('save v8 sem testMode vira v10 com marca falsa', () async {
    final state = jsonDecode(jsonEncode(GameState.newGame().toJson()));
    (state as Map)['saveVersion'] = 8;
    state.remove('testMode');
    final parsed = GameState.fromJson(Map<String, dynamic>.from(state));
    expect(parsed.saveVersion, 10);
    expect(parsed.testMode, isFalse);
  });

  test('ações de QA alteram estado e são bloqueadas com opção desligada', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.toggleTestMode();

    final spawned = c.testGenerateCreature('pikachu');
    expect(spawned, contains('PIKACHU'));
    expect(c.state.team, hasLength(1));
    expect(c.state.team.first.level, 50);
    expect(c.state.dexOwned, contains('pikachu'));

    final itemsMsg = c.testGiveAllItems();
    expect(itemsMsg, isNotEmpty);
    expect(c.state.items['master_ball'], 999);
    expect(c.state.items['tm01'], greaterThanOrEqualTo(99));
    expect(c.state.items['hm01'], greaterThanOrEqualTo(99));

    c.testMaxMoneyAndBadges();
    expect(c.state.badges, 0xFF);
    expect(c.state.money, GameState.maxMoney);
    expect(c.state.coins, GameState.maxCoins);

    c.testCompleteDex();
    expect(c.state.dexSeen, hasLength(151));
    expect(c.state.dexOwned, hasLength(151));

    c.testApplyStoryFlags();
    expect(c.state.flags, contains('event_got_pokedex'));
    expect(c.state.flags, contains('EVENT_2ND_LOCK_OPENED'));

    c.state.flags.addAll({'static:npc_1', 'event_got_eevee', 'beat:x'});
    final reset = c.testResetStaticEncounters();
    expect(reset, isNotEmpty);
    expect(c.state.flags.contains('static:npc_1'), isFalse);
    expect(c.state.flags.contains('event_got_eevee'), isFalse);
    expect(c.state.flags.contains('beat:x'), isTrue);
  });

  test('teleporte e encontro forçado usam mapa/tile válidos', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.toggleTestMode();
    c.state.team.add(Creature.create('pikachu', 50));

    expect(c.testTeleportTo('viridian_forest'), contains('Floresta'));
    expect(c.state.mapId, 'viridian_forest');
    final map = Maps.get('viridian_forest');
    expect(map.isSolid(c.state.x, c.state.y), isFalse);
    expect(map.isWater(c.state.x, c.state.y), isFalse);

    expect(c.testSpawnWild('mewtwo'), contains('MEWTWO'));
    expect(c.battle, isNotNull);
    expect(c.battle!.enemyTeam.first.speciesId, 'mewtwo');
    expect(c.screens.top.name, 'battle');
  });

  testWidgets('opções alternam MODO TESTE e o painel teleporta com busca',
      (tester) async {
    final c = GameController();
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(
      home: GbScaled(
        child: OptionsPanel(ctrl: c, onClose: () {}),
      ),
    ));
    for (var i = 0; i < 13; i++) {
      c.input.down(Btn.down);
    }
    c.input.down(Btn.right);
    await tester.pump();
    expect(c.testModeOption, isTrue);
    expect(c.state.testMode, isTrue);

    c.openTestPanel();
    expect(c.screens.top.name, 'testPanel');
    await tester.pumpWidget(MaterialApp(
      home: TestPanelOverlay(ctrl: c),
    ));
    expect(find.text('MODO TESTE'), findsOneWidget);
    expect(find.text('TELEPORTE'), findsOneWidget);

    c.input.down(Btn.a);
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'pallet');
    await tester.pump();
    expect(find.textContaining('Vila Pallet'), findsOneWidget);
    c.input.down(Btn.a);
    await tester.pump();
    expect(c.state.mapId, 'pallet_town');
    expect(c.testModeOpen, isFalse);
    c.input.reset();
  });

  testWidgets('painel gera criatura pela busca de espécie', (tester) async {
    final c = GameController();
    addTearDown(c.dispose);
    c.toggleTestMode();
    await tester.pumpWidget(MaterialApp(
      home: TestPanelOverlay(ctrl: c),
    ));
    c.input.down(Btn.down);
    c.input.down(Btn.a);
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), '151');
    await tester.pump();
    c.input.down(Btn.a);
    await tester.pump();
    expect(c.state.team, hasLength(1));
    expect(c.state.team.first.speciesId, 'mew');
    expect(c.state.team.first.level, 50);
    c.input.reset();
  });
}
