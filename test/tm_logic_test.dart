import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/tm_logic.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  Creature mon() => Creature.create('faisca', 5);

  test('aprende TM quando há espaço e gasta uma carga', () {
    final c = mon();
    final ctrl = GameController();
    ctrl.state.team.add(c);
    ctrl.state.items['item_tm02'] = 1;
    final r = ctrl.teachTm('tm02', c);
    expect(r.status, TmTeachStatus.taught);
    expect(c.moves.any((m) => m.id == 'trovao'), isTrue);
    expect(ctrl.state.itemCount('item_tm02'), 0);
  });

  test('não gasta TM se a criatura já conhece o golpe', () {
    final c = mon();
    c.moves.add(MoveSlot('trovao', Data.moves['trovao']!.pp));
    final ctrl = GameController();
    ctrl.state.items['item_tm02'] = 1;
    final r = ctrl.teachTm('tm02', c);
    expect(r.status, TmTeachStatus.alreadyKnown);
    expect(ctrl.state.itemCount('item_tm02'), 1);
  });

  test('com quatro golpes exige escolher qual esquecer', () {
    final c = mon()
      ..moves = [
        for (final id in ['investida', 'centelha', 'rapido', 'choque'])
          MoveSlot(id, Data.moves[id]!.pp),
      ];
    final ctrl = GameController();
    ctrl.state.items['item_tm02'] = 1;
    final needs = ctrl.teachTm('tm02', c);
    expect(needs.status, TmTeachStatus.needsSlot);
    expect(ctrl.state.itemCount('item_tm02'), 1);
    final done = ctrl.teachTm('tm02', c, replaceSlot: 1);
    expect(done.status, TmTeachStatus.replaced);
    expect(c.moves[1].id, 'trovao');
    expect(ctrl.state.itemCount('item_tm02'), 0);
  });

  test('TM sem item no inventário não ensina', () {
    final c = mon();
    final ctrl = GameController();
    final r = ctrl.teachTm('tm02', c);
    expect(r.status, TmTeachStatus.invalid);
    expect(c.moves.any((m) => m.id == 'trovao'), isFalse);
  });
}
