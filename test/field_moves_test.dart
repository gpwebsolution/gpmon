import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/field_moves.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/rare_candy_logic.dart';
import 'package:gpmon/ui/pause_overlay.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
  });

  Creature mon(String species, int level, {List<String> moves = const []}) {
    final c = Creature.create(species, level);
    if (moves.isNotEmpty) {
      c.moves = [
        for (final id in moves) MoveSlot(id, Data.moves[id]!.pp),
      ];
    }
    return c;
  }

  test('os cinco HMs existem e são reutilizáveis', () {
    for (final id in ['cut', 'fly', 'surf', 'strength', 'flash']) {
      expect(Data.moves[id], isNotNull, reason: id);
    }
    for (final hm in ['hm01', 'hm02', 'hm03', 'hm04', 'hm05']) {
      final def = Data.tms[hm]!;
      expect(def.hm, isTrue, reason: hm);
      expect(Data.items[def.item], isNotNull, reason: hm);
    }
  });

  test('disponibilidade depende da equipe, da insígnia, do item e da flag', () {
    final s = GameState.newGame();
    s.team = [
      mon('bulbasaur', 10, moves: ['cut', 'surf'])
    ];
    expect(FieldMoves.canCut(s), isFalse);
    expect(FieldMoves.canSurf(s), isFalse);
    s.setBadge(1);
    expect(FieldMoves.canCut(s), isTrue);
    expect(FieldMoves.canSurf(s), isFalse);
    s.setBadge(4);
    expect(FieldMoves.canSurf(s), isTrue);
    expect(FieldMoves.canStrength(s), isFalse);
    expect(FieldMoves.canFlash(s), isFalse);
    expect(FieldMoves.available(s), {FieldMove.cut, FieldMove.surf});

    final story = GameState.newGame()..flags.add('surf');
    expect(FieldMoves.canSurf(story), isTrue);

    expect(FieldMoves.hasBicycle(s), isFalse);
    expect(FieldMoves.toggleBike(s), isFalse);
    expect(FieldMoves.canFish(s), isFalse);
    s.addItem('bicycle', 1);
    s.addItem('old_rod', 1);
    expect(FieldMoves.toggleBike(s), isTrue);
    expect(FieldMoves.canRideBike(s), isTrue);
    expect(FieldMoves.canFish(s), isTrue);
    expect(FieldMoves.bestRod(s), 'old_rod');
    s.addItem('super_rod', 1);
    expect(FieldMoves.bestRod(s), 'super_rod');
    expect(FieldMoves.toggleBike(s), isTrue);
    expect(FieldMoves.canRideBike(s), isFalse);
  });

  test('ids do Red (Gen 1) também habilitam CORTE e FORÇA', () {
    final s = GameState.newGame();
    final c = mon('bulbasaur', 10)
      ..moves = [MoveSlot('cut', 30), MoveSlot('strength', 15)];
    s.team = [c];
    expect(FieldMoves.canCut(s), isFalse);
    s.setBadge(1);
    s.setBadge(3);
    expect(FieldMoves.canCut(s), isTrue);
    expect(FieldMoves.canStrength(s), isTrue);
    expect(FieldMoves.canSurf(s), isFalse);
  });

  test('cada golpe de campo exige a insígnia certa do Red', () {
    final s = GameState.newGame()
      ..mapId = 'pallet_town'
      ..team = [
        mon('bulbasaur', 10, moves: ['cut', 'fly', 'surf', 'strength', 'flash'])
      ];
    FieldMoves.markTownVisited(s, 'pallet_town');
    for (final move in FieldMove.values) {
      expect(FieldMoves.canUse(s, move), isFalse,
          reason: '${move.name} sem insígnia');
    }
    expect(FieldMoves.requiredBadge(FieldMove.cut), 1);
    expect(FieldMoves.requiredBadge(FieldMove.fly), 2);
    expect(FieldMoves.requiredBadge(FieldMove.strength), 3);
    expect(FieldMoves.requiredBadge(FieldMove.surf), 4);
    expect(FieldMoves.requiredBadge(FieldMove.flash), 0);
    s.setBadge(1);
    expect(FieldMoves.canCut(s), isTrue);
    s.setBadge(2);
    expect(FieldMoves.canFly(s), isTrue);
    s.setBadge(3);
    expect(FieldMoves.canStrength(s), isTrue);
    s.setBadge(4);
    expect(FieldMoves.canSurf(s), isTrue);
    s.setBadge(0);
    expect(FieldMoves.canFlash(s), isTrue);
  });

  test('VOAR só de mapa externo e para cidades já visitadas', () {
    final s = GameState.newGame();
    s.team = [
      mon('pidgey', 10, moves: ['fly'])
    ];
    s.setBadge(2);
    expect(FieldMoves.isOutsideMap(s), isFalse);
    expect(FieldMoves.canFly(s), isFalse);
    s.mapId = 'pallet_town';
    expect(FieldMoves.isOutsideMap(s), isTrue);
    expect(FieldMoves.visitedTowns(s), isEmpty);
    expect(FieldMoves.canFly(s), isFalse);
    FieldMoves.markTownVisited(s, 'pallet_town');
    FieldMoves.markTownVisited(s, 'viridian_city');
    expect(FieldMoves.canFly(s), isTrue);
    expect(
      FieldMoves.visitedTowns(s).map((w) => w.mapId),
      ['pallet_town', 'viridian_city'],
    );
    expect(flyWarps['celadon_city']!.x, 41);
    expect(flyWarps['celadon_city']!.y, 10);

    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'pallet_town'
      ..team = [
        mon('pidgey', 10, moves: ['fly'])
      ]
      ..setBadge(2);
    FieldMoves.markTownVisited(c.state, 'pallet_town');
    expect(c.flyTo('viridian_city'), isFalse);
    expect(c.flyTo('pallet_town'), isTrue);
  });

  test('HM ensina sem ser consumida; TM continua consumida', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.addItem('hm01', 1);
    c.state.addItem('tm03', 1);
    final a = mon('bulbasaur', 10, moves: ['tackle']);
    final b = mon('bulbasaur', 10, moves: ['tackle']);

    expect(c.teachTm('hm01', a).learned, isTrue);
    expect(c.state.itemCount('hm01'), 1);
    expect(c.teachTm('hm01', b).learned, isTrue);
    expect(c.state.itemCount('hm01'), 1);

    expect(c.teachTm('tm03', a).learned, isTrue);
    expect(c.state.itemCount('tm03'), 0);
  });

  test('Doce Raro sobe nível, aprende golpe e evolui no limiar', () {
    final c = mon('bulbasaur', 15);
    c.hp = 5;
    final result = RareCandyLogic.apply(c);
    expect(result.raised, isTrue);
    expect(c.level, 16);
    expect(c.hp, greaterThan(5));
    expect(c.speciesId, 'ivysaur');
    expect(result.message, contains('IVYSAUR'));

    final maxed = mon('bulbasaur', 100);
    final capped = RareCandyLogic.apply(maxed);
    expect(capped.raised, isFalse);
    expect(maxed.level, 100);
  });

  test('Corda de Fuga consome o item e Doce Raro consome ao aplicar', () {
    final c = GameController();
    addTearDown(c.dispose);
    expect(c.useEscapeRope(), isFalse);
    c.state.addItem('escape_rope', 1);
    expect(c.useEscapeRope(), isTrue);
    expect(c.state.itemCount('escape_rope'), 0);

    c.state.team = [mon('bulbasaur', 5)];
    c.state.addItem('rare_candy', 1);
    expect(c.useRareCandyOutside(c.state.team.first), contains('nível 6'));
    expect(c.state.itemCount('rare_candy'), 0);
  });

  test('startFishing com Old Rod pesca Magikarp nv5 (fiel ao Red)', () async {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.team = [mon('bulbasaur', 10)];
    c.state.addItem('old_rod', 1);
    c.startFishing(Maps.get('route_21'));
    expect(c.dialog, isNotNull);
    expect(c.dialog!.pages.first, contains('Vara Velha'));
    expect(c.dialog!.pages.last, 'Oh!\nÉ uma fisgada!');
    c.closeDialog(0);
    await Future<void>.delayed(Duration.zero);
    expect(c.battle, isNotNull);
    expect(c.battle!.enemyTeam.first.speciesId, 'magikarp');
    expect(c.battle!.enemyTeam.first.level, 5);
  });
  testWidgets('POKéMON com VOAR abre o mapa e vai à cidade visitada',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(540, 780);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c = GameController();
    addTearDown(c.dispose);
    c.state
      ..mapId = 'pallet_town'
      ..team = [
        mon('pidgey', 10, moves: ['fly'])
      ]
      ..setBadge(2);
    FieldMoves.markTownVisited(c.state, 'pallet_town');
    FieldMoves.markTownVisited(c.state, 'viridian_city');
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: PauseOverlay(ctrl: c)));
    await tester.pump();
    expect(find.text('VOAR'), findsNothing);
    c.input.down(Btn.a);
    await tester.pump();
    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('VOAR PARA'), findsOneWidget);
    expect(find.text('PALLET TOWN'), findsOneWidget);
    expect(find.text('VIRIDIAN CITY'), findsOneWidget);
    c.input.down(Btn.down);
    c.input.down(Btn.a);
    await tester.pump();
    expect(c.state.flags, contains(FieldMoves.visitedFlag('viridian_city')));
    expect(tester.takeException(), isNull);
  });
}
