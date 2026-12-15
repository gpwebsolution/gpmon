import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/field_moves.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/rare_candy_logic.dart';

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

  test('os quatro golpes de campo e as HMs existem e são reutilizáveis', () {
    for (final id in ['corte', 'surf', 'forca', 'flash']) {
      expect(Data.moves[id], isNotNull, reason: id);
    }
    for (final hm in ['hm01', 'hm02', 'hm03', 'hm04']) {
      final def = Data.tms[hm]!;
      expect(def.hm, isTrue, reason: hm);
      expect(Data.items[def.item], isNotNull, reason: hm);
    }
  });

  test('disponibilidade depende da equipe, do item e da flag de história', () {
    final s = GameState.newGame();
    s.team = [
      mon('brasito', 10, moves: ['corte', 'surf'])
    ];
    expect(FieldMoves.canCut(s), isTrue);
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
    s.addItem('rod', 1);
    expect(FieldMoves.toggleBike(s), isTrue);
    expect(FieldMoves.canRideBike(s), isTrue);
    expect(FieldMoves.canFish(s), isTrue);
    expect(FieldMoves.toggleBike(s), isTrue);
    expect(FieldMoves.canRideBike(s), isFalse);
  });

  test('ids do Red (Gen 1) também habilitam CORTE e FORÇA', () {
    final s = GameState.newGame();
    final c = mon('brasito', 10)
      ..moves = [MoveSlot('cut', 30), MoveSlot('strength', 15)];
    s.team = [c];
    expect(FieldMoves.canCut(s), isTrue);
    expect(FieldMoves.canStrength(s), isTrue);
    expect(FieldMoves.canSurf(s), isFalse);
  });

  test('HM ensina sem ser consumida; TM continua consumida', () {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.addItem('item_hm02', 1);
    c.state.addItem('item_tm01', 1);
    final a = mon('brasito', 10, moves: ['investida']);
    final b = mon('gotinha', 10, moves: ['investida']);

    expect(c.teachTm('hm02', a).learned, isTrue);
    expect(c.state.itemCount('item_hm02'), 1);
    expect(c.teachTm('hm02', b).learned, isTrue);
    expect(c.state.itemCount('item_hm02'), 1);

    expect(c.teachTm('tm01', a).learned, isTrue);
    expect(c.state.itemCount('item_tm01'), 0);
  });

  test('Doce Raro sobe nível, aprende golpe e evolui no limiar', () {
    final c = mon('brasito', 11);
    c.hp = 5;
    final result = RareCandyLogic.apply(c);
    expect(result.raised, isTrue);
    expect(c.level, 12);
    expect(c.hp, greaterThan(5));
    expect(c.speciesId, 'chamarao');
    expect(result.message, contains('Chamarão'));

    final maxed = mon('brasito', 100);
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

    c.state.team = [mon('brasito', 5)];
    c.state.addItem('rare_candy', 1);
    expect(c.useRareCandyOutside(c.state.team.first), contains('nível 6'));
    expect(c.state.itemCount('rare_candy'), 0);
  });

  test('startFishing usa a tabela de pesca do mapa', () async {
    final c = GameController();
    addTearDown(c.dispose);
    c.state.team = [mon('gotinha', 10)];
    final fish = Data.encounters['fish_sea']!;
    final allowed = {for (final slot in fish.slots) slot.species};
    c.startFishing(Maps.get('sea_route'));
    await Future<void>.delayed(Duration.zero);
    expect(c.battle, isNotNull);
    expect(allowed, contains(c.battle!.enemyTeam.first.speciesId));
  });
}
