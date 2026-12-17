import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/tm_logic.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.loadGen1();
  });

  Creature mon() => Creature.create('bulbasaur', 5);

  test('aprende TM quando há espaço e gasta uma carga', () {
    final c = mon();
    final ctrl = GameController();
    ctrl.state.team.add(c);
    ctrl.state.items['tm03'] = 1;
    final r = ctrl.teachTm('tm03', c);
    expect(r.status, TmTeachStatus.taught);
    expect(c.moves.any((m) => m.id == 'swords_dance'), isTrue);
    expect(ctrl.state.itemCount('tm03'), 0);
  });

  test('não gasta TM se a criatura já conhece o golpe', () {
    final c = mon();
    c.moves.add(MoveSlot('swords_dance', Data.moves['swords_dance']!.pp));
    final ctrl = GameController();
    ctrl.state.items['tm03'] = 1;
    final r = ctrl.teachTm('tm03', c);
    expect(r.status, TmTeachStatus.alreadyKnown);
    expect(ctrl.state.itemCount('tm03'), 1);
  });

  test('com quatro golpes exige escolher qual esquecer', () {
    final c = mon()
      ..moves = [
        for (final id in ['tackle', 'growl', 'leech_seed', 'vine_whip'])
          MoveSlot(id, Data.moves[id]!.pp),
      ];
    final ctrl = GameController();
    ctrl.state.items['tm03'] = 1;
    final needs = ctrl.teachTm('tm03', c);
    expect(needs.status, TmTeachStatus.needsSlot);
    expect(ctrl.state.itemCount('tm03'), 1);
    final done = ctrl.teachTm('tm03', c, replaceSlot: 1);
    expect(done.status, TmTeachStatus.replaced);
    expect(c.moves[1].id, 'swords_dance');
    expect(ctrl.state.itemCount('tm03'), 0);
  });

  test('TM sem item no inventário não ensina', () {
    final c = mon();
    final ctrl = GameController();
    final r = ctrl.teachTm('tm03', c);
    expect(r.status, TmTeachStatus.invalid);
    expect(c.moves.any((m) => m.id == 'swords_dance'), isFalse);
  });

  test('recusa TM incompatível com a espécie sem gastar o item', () {
    final c = mon();
    final ctrl = GameController();
    ctrl.state.items['tm01'] = 1;
    final r = ctrl.teachTm('tm01', c);
    expect(r.status, TmTeachStatus.incompatible);
    expect(c.moves.any((m) => m.id == 'mega_punch'), isFalse);
    expect(ctrl.state.itemCount('tm01'), 1);
  });

  test('espécie sem TMs (tmhm vazio) recusa qualquer máquina', () {
    final caterpie = Creature.create('caterpie', 5);
    final ctrl = GameController();
    ctrl.state.items['tm06'] = 1;
    expect(ctrl.teachTm('tm06', caterpie).status, TmTeachStatus.incompatible);
    expect(Data.species['caterpie']!.tmhm, isEmpty);
    expect(Data.species['bulbasaur']!.tmhm, contains('toxic'));
  });
}
