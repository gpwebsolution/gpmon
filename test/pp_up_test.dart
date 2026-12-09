import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/pp_up_logic.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  Creature mon(String move) => Creature.create('brasito', 5)
    ..moves = [MoveSlot(move, Data.moves[move]!.pp)];

  test('PP Up sobe o máximo e o PP atual até três vezes', () {
    final c = mon('investida');
    final slot = c.moves.first;
    final base = slot.maxPp;
    expect(slot.ppUps, 0);
    expect(slot.pp, base);

    for (var i = 1; i <= MoveSlot.maxPpUps; i++) {
      final r = PpUpLogic.apply(c, 0);
      expect(r.status, PpUpStatus.raised);
      expect(slot.ppUps, i);
      expect(slot.maxPp, base + (base * i) ~/ 5);
      expect(slot.pp, slot.maxPp);
    }

    final maxed = PpUpLogic.apply(c, 0);
    expect(maxed.status, PpUpStatus.maxed);
    expect(slot.ppUps, MoveSlot.maxPpUps);
    expect(PpUpLogic.anyAvailable(c), isFalse);
  });

  test('PP Up não passa do teto de PP do golpe', () {
    final c = mon('investida');
    final slot = c.moves.first;
    final cap = slot.move.pp + (slot.move.pp * MoveSlot.maxPpUps) ~/ 5;
    for (var i = 0; i < 10; i++) {
      PpUpLogic.apply(c, 0);
    }
    expect(slot.maxPp, cap);
    expect(slot.ppUps, MoveSlot.maxPpUps);
  });

  test('slot inválido não consome nem altera nada', () {
    final c = mon('investida');
    final r = PpUpLogic.apply(c, 9);
    expect(r.status, PpUpStatus.invalid);
    expect(c.moves.first.ppUps, 0);
  });

  test('ppUps persiste no JSON do golpe', () {
    final slot = MoveSlot('investida', 5, ppUps: 2);
    final back = MoveSlot.fromJson(slot.toJson());
    expect(back.id, 'investida');
    expect(back.pp, 5);
    expect(back.ppUps, 2);
    expect(back.maxPp, slot.maxPp);
  });

  test('save antigo sem ppUps lê como zero', () {
    final back = MoveSlot.fromJson({'id': 'investida', 'pp': 3});
    expect(back.ppUps, 0);
  });

  test('item PP Up existe no catálogo e no bolso de itens', () {
    final item = Data.items['pp_up'];
    expect(item, isNotNull);
    expect(item!.isPpUp, isTrue);
    expect(item.pocket, 'items');
  });

  test('curar restaura o PP até o máximo com PP Up', () {
    final c = mon('investida');
    c.moves.first.applyPpUp();
    final max = c.moves.first.maxPp;
    c.moves.first.pp = 1;
    c.heal();
    expect(c.moves.first.pp, max);
  });
}
