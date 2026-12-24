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

  test('QA existe em debug por flag de compilação, sem opt-in ou marca', () {
    final c = GameController();
    addTearDown(c.dispose);
    expect(c.testModeEnabled, isTrue);
    expect(c.state.options.containsKey('testMode'), isFalse);
    expect(c.state.toJson().containsKey('testMode'), isFalse);

    final spawned = c.testGenerateCreature('pikachu');
    expect(spawned, contains('PIKACHU'));
    expect(c.state.team, hasLength(1));
    expect(c.state.team.first.level, 50);
  });

  test('save nunca grava testMode e opção legada é descartada', () async {
    final previous = SaveService.storage;
    SaveService.storage = MemorySaveStorage();
    addTearDown(() => SaveService.storage = previous);

    final c = GameController()..newGame();
    addTearDown(c.dispose);
    c.state.options['testMode'] = true;
    expect(await SaveService.save(c.state, slot: 0), isTrue);

    final raw = await SaveService.storage.read('gpmon_save_v2_slot0');
    final envelope = jsonDecode(raw!) as Map;
    final state = envelope['state'] as Map;
    expect(state.containsKey('testMode'), isFalse);
    expect((state['options'] as Map).containsKey('testMode'), isFalse);

    final loaded = await SaveService.load(slot: 0);
    expect(loaded, isNotNull);
    expect(loaded!.options.containsKey('testMode'), isFalse);
    expect(loaded.toJson().containsKey('testMode'), isFalse);
  });

  test('save legado com testMode=true é carregado sem o campo', () async {
    final state = jsonDecode(jsonEncode(GameState.newGame().toJson()));
    (state as Map)['saveVersion'] = 8;
    state['testMode'] = true;
    (state['options'] as Map)['testMode'] = true;
    final parsed = GameState.fromJson(Map<String, dynamic>.from(state));
    expect(parsed.saveVersion, 11);
    expect(parsed.toJson().containsKey('testMode'), isFalse);
    expect(parsed.options.containsKey('testMode'), isFalse);
  });

  test('ações de QA alteram estado', () {
    final c = GameController();
    addTearDown(c.dispose);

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

    c.state.flags.addAll({
      'static:npc_1',
      'event_got_eevee',
      'event_got_dome_fossil',
      'event_got_helix_fossil',
      'event_got_hitmonlee',
      'event_defeated_fighting_dojo',
      'beat:x',
    });
    final reset = c.testResetStaticEncounters();
    expect(reset, isNotEmpty);
    expect(c.state.flags.contains('static:npc_1'), isFalse);
    expect(c.state.flags.contains('event_got_eevee'), isFalse);
    expect(c.state.flags.contains('event_got_dome_fossil'), isFalse);
    expect(c.state.flags.contains('event_got_helix_fossil'), isFalse);
    expect(c.state.flags.contains('event_got_hitmonlee'), isFalse);
    expect(c.state.flags.contains('event_defeated_fighting_dojo'), isFalse);
    expect(c.state.flags.contains('beat:x'), isTrue);
  });

  test('teleporte e encontro forçado usam mapa/tile válidos', () {
    final c = GameController();
    addTearDown(c.dispose);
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

  testWidgets('painel de QA teleporta com busca', (tester) async {
    final c = GameController();
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GbScaled(
        child: Container(),
      ),
    ));

    c.openTestPanel();
    expect(c.screens.top.name, 'testPanel');
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: TestPanelOverlay(ctrl: c),
    ));
    expect(find.text('MODO TESTE'), findsOneWidget);
    expect(find.text('TELEPORTE'), findsOneWidget);

    c.input.down(Btn.a);
    await tester.pump();
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'pallet');
    await tester.pump();
    expect(find.textContaining('Cidade Pallet'), findsOneWidget);
    c.input.down(Btn.a);
    await tester.pump();
    expect(c.state.mapId, 'pallet_town');
    expect(c.testModeOpen, isFalse);
    c.input.reset();
  });

  testWidgets('painel gera criatura pela busca de espécie', (tester) async {
    final c = GameController();
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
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
