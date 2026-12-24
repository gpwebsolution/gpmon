import 'package:flame/components.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/oak_quest.dart';
import 'package:gpmon/game/script/scripts.dart';
import 'package:gpmon/game/world_game.dart';

class _Silent implements AudioBackend {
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
  Future<void> playJingle(String asset, {required double volume}) async {}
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

Future<void> _closeUntilQuiet(
    WidgetTester tester, GameController ctrl, RpgGame game) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump();
    if (ctrl.dialog != null) {
      if (ctrl.state.mapId == 'oaks_lab' &&
          ctrl.dialog!.pages.join('\n').contains('POKé BOLA')) {
        return;
      }
      ctrl.closeDialog(0);
      await tester.pump();
    }
    for (var j = 0; j < 40; j++) {
      game.update(0.05);
    }
    await tester.pump();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await Scripts.load();
    await AudioService.instance.init(
      backend: _Silent(),
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  test('Oak só aparece em Pallet depois da flag e as bolas somem após escolha',
      () {
    final palletOak = Maps.get('pallet_town').npcs.singleWhere(
          (n) => n.properties['textId'] == 'TEXT_PALLETTOWN_OAK',
        );
    expect(npcHiddenByStory(palletOak, {}), isTrue);
    expect(npcHiddenByStory(palletOak, {oakAppearedInPalletFlag}), isFalse);
    expect(
      npcHiddenByStory(
        palletOak,
        {oakAppearedInPalletFlag, followedOakIntoLabFlag},
      ),
      isTrue,
    );

    final balls = Maps.get('oaks_lab')
        .npcs
        .where((n) => n.properties['originalSprite'] == 'SPRITE_POKE_BALL')
        .toList();
    expect(balls, hasLength(3));
    expect(balls.map((b) => b.role.name), everyElement('pokeball'));
    expect(balls.map((b) => b.sprite), everyElement('poke_ball'));
    expect(balls.every((b) => npcHiddenByStory(b, {})), isFalse);
    expect(
      balls.every((b) => npcHiddenByStory(b, {oakStarterFlag})),
      isTrue,
    );
    final chosen = {oakStarterFlag, 'starter:charmander'};
    final hidden = balls
        .where((b) => npcHiddenByStory(b, chosen))
        .map((b) => b.starterIndex);
    expect(hidden, unorderedEquals([1, 2]));
    final visible = balls
        .where((b) => !npcHiddenByStory(b, chosen))
        .map((b) => b.starterIndex);
    expect(visible, [3]);
  });

  test('scripts de Pallet e do laboratório estão vinculados aos textIds', () {
    expect(
        Scripts.scriptForTextId('TEXT_PALLETTOWN_OAK'), 'gen1_pallettownoak');
    expect(Scripts.scriptForTextId('TEXT_OAKSLAB_OAK1'), 'gen1_oakslaboak1');
    expect(Scripts.scriptForTextId('TEXT_OAKSLAB_OAK2'), isNull);
    expect(Scripts.scriptForTextId('TEXT_OAKSLAB_CHARMANDER_POKE_BALL'),
        'gen1_oakslabcharmanderpokeball');
  });

  test('save antigo com inicial ganha flags novas sem perder starter', () {
    final old = GameState.newGame().toJson();
    old['mapId'] = 'viridian_city';
    old['flags'] = ['intro', 'starter', 'starter:bulbasaur'];
    final parsed = GameState.fromJson(old);
    expect(parsed.flags, contains('starter'));
    expect(parsed.flags, contains('starter:bulbasaur'));
    expect(parsed.flags, contains(followedOakIntoLabFlag));
    expect(parsed.flags, contains(oakAppearedInPalletFlag));
    expect(parsed.flags, contains(oakGotStarterFlag));
  });

  testWidgets('passo ao norte de Pallet dispara Oak e leva ao laboratório',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'pallet_town'
      ..x = 10
      ..y = 2
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _boot(tester, ctrl);

    ctrl.input.down(Btn.up);
    for (var i = 0; i < 20; i++) {
      game.update(0.05);
    }
    await tester.pump();

    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('OAK'));
    expect(ctrl.state.flags, contains(oakAppearedInPalletFlag));
    expect(ctrl.state.mapId, 'pallet_town');

    ctrl.input.up(Btn.up);
    await _closeUntilQuiet(tester, ctrl, game);

    expect(ctrl.state.flags, contains(followedOakIntoLabFlag));
    expect(ctrl.state.mapId, 'oaks_lab');
    expect(ctrl.state.flags, contains(oakLabIntroDoneFlag));
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('POKé BOLA'));
  });

  testWidgets('Poké Bola antes de Oak pedir só mostra o texto das bolas',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'oaks_lab'
      ..x = 6
      ..y = 4
      ..dir = Dir.up.index
      ..flags.addAll([
        'intro',
        oakAppearedInPalletFlag,
        followedOakIntoLabFlag,
        oakLabIntroDoneFlag,
      ]);
    final game = await _boot(tester, ctrl);

    game.interact();
    await tester.pump();
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('Poké'));
    expect(ctrl.dialog!.pages.join('\n'), contains('BOLAs'));
    expect(ctrl.state.team, isEmpty);
    expect(ctrl.state.flags, isNot(contains('starter')));
  });

  testWidgets('com inicial a saída norte de Pallet chega à Rota 1',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'pallet_town'
      ..x = 10
      ..y = 2
      ..dir = Dir.up.index
      ..flags.addAll([
        'intro',
        'starter',
        'starter:charmander',
        oakGotStarterFlag,
        oakAppearedInPalletFlag,
        followedOakIntoLabFlag,
        oakLabIntroDoneFlag,
      ]);
    final game = await _boot(tester, ctrl);

    ctrl.input.down(Btn.up);
    for (var i = 0; i < 30 && ctrl.state.mapId == 'pallet_town'; i++) {
      game.update(0.05);
    }
    ctrl.input.up(Btn.up);
    await tester.pump();

    expect(ctrl.state.mapId, 'route_1');
    expect(ctrl.dialog, isNull);
  });

  testWidgets('sem inicial a saída do laboratório fica bloqueada',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'oaks_lab'
      ..x = 4
      ..y = 10
      ..dir = Dir.down.index
      ..flags.addAll([
        'intro',
        oakLabIntroDoneFlag,
        oakAskedToChooseMonFlag,
      ]);
    final game = await _boot(tester, ctrl);

    ctrl.input.down(Btn.down);
    for (var i = 0; i < 20; i++) {
      game.update(0.05);
    }
    await tester.pump();

    expect(ctrl.state.mapId, 'oaks_lab');
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('Escolha'));
    ctrl.input.up(Btn.down);
  });

  testWidgets('entrar direto no laboratório antes de Oak inicia a escolha',
      (tester) async {
    final ctrl = GameController()..newGame();
    addTearDown(ctrl.dispose);
    ctrl.state
      ..mapId = 'oaks_lab'
      ..x = 5
      ..y = 10
      ..dir = Dir.up.index
      ..flags.add('intro');
    final game = await _boot(tester, ctrl);
    await tester.pump();

    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.pages.join('\n'), contains('POKé BOLAS'));
    expect(
        ctrl.state.flags,
        containsAll([
          oakLabIntroDoneFlag,
          oakAskedToChooseMonFlag,
        ]));

    ctrl.closeDialog(0);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    for (var i = 0; i < 20; i++) {
      game.update(0.05);
    }
    await tester.pump();

    expect(ctrl.scriptRunning, isFalse);
    final ball =
        Maps.get('oaks_lab').npcs.singleWhere((n) => n.starterIndex == 1);
    ctrl.interactNpc(ball);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(ctrl.starterDexSpecies, 'charmander');
    ctrl.closeStarterDex();
    for (var i = 0;
        i < 20 && (ctrl.dialog == null || ctrl.dialog!.choices.isEmpty);
        i++) {
      await tester.pump(const Duration(milliseconds: 30));
    }
    expect(ctrl.dialog, isNotNull);
    expect(ctrl.dialog!.choices, ['SIM', 'NÃO']);
    ctrl.closeDialog(0);
    for (var i = 0; i < 80; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (ctrl.dialog != null) {
        ctrl.closeDialog(0);
      } else if (ctrl.battle != null) {
        ctrl.finishBattle(BattleResult.win);
      } else if (!ctrl.scriptRunning && ctrl.state.team.isNotEmpty) {
        break;
      }
      await tester.pump();
    }
    expect(ctrl.state.team.map((c) => c.speciesId), contains('charmander'));
    expect(ctrl.state.flags, contains('starter:charmander'));
  });

  test('save no laboratório sem Oak ter pedido é reparado ao carregar', () {
    final raw = GameState.newGame().toJson();
    raw['mapId'] = 'oaks_lab';
    raw['flags'] = ['intro', oakLabIntroDoneFlag];
    final state = GameState.fromJson(raw);
    expect(state.flags, contains(oakAskedToChooseMonFlag));
  });
}
