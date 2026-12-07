import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

Battle _battle(Creature c) {
  final s = GameState.newGame()..team.addAll([c]);
  final b = Battle(
    playerTeam: s.team,
    enemyTeam: [Creature.create('pedrita', 5)],
    state: s,
    rng: Random(1),
  );
  // Evita a resposta do inimigo para testar só o efeito do item.
  b.over = true;
  return b;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('Antídoto cura veneno e é consumido', () {
    final c = Creature.create('folhinha', 20)..status = Status.poison;
    final b = _battle(c)..state.addItem('antidote', 1);

    final ev = b.useMedicine(0, 'antidote');

    expect(c.status, Status.none);
    expect(b.state.itemCount('antidote'), 0);
    expect(
      ev.any((e) => e.kind == EvKind.statusChange && e.status == Status.none),
      isTrue,
    );
  });

  test('Antídoto não cura queimadura e não é consumido', () {
    final c = Creature.create('folhinha', 20)..status = Status.burn;
    final b = _battle(c)..state.addItem('antidote', 1);

    final ev = b.useMedicine(0, 'antidote');

    expect(c.status, Status.burn);
    expect(b.state.itemCount('antidote'), 1);
    expect(ev.single.text, 'Não terá efeito.');
  });

  test('Revive restaura metade do HP de uma criatura desmaiada', () {
    final c = Creature.create('folhinha', 20)..hp = 0;
    final expected = max(1, (c.maxHp * 0.5).round());
    final b = _battle(c)..state.addItem('revive', 1);

    b.useMedicine(0, 'revive');

    expect(c.hp, expected);
    expect(b.state.itemCount('revive'), 0);
  });

  test('Revive Máximo restaura todo o HP e não age em quem está de pé', () {
    final c = Creature.create('folhinha', 20)..hp = 0;
    final b = _battle(c)..state.addItem('maxrevive', 2);

    b.useMedicine(0, 'maxrevive');
    expect(c.hp, c.maxHp);

    final ev = b.useMedicine(0, 'maxrevive');
    expect(ev.single.text, 'Não terá efeito.');
    expect(b.state.itemCount('maxrevive'), 1);
  });

  test('Poção Máxima enche o HP e não revive desmaiado', () {
    final c = Creature.create('folhinha', 20)..hp = 1;
    final b = _battle(c)..state.addItem('maxpotion', 2);
    b.useMedicine(0, 'maxpotion');
    expect(c.hp, c.maxHp);

    c.hp = 0;
    final ev = b.useMedicine(0, 'maxpotion');
    expect(c.hp, 0);
    expect(ev.single.text, 'Não terá efeito.');
    expect(b.state.itemCount('maxpotion'), 1);
  });

  test('Hiper Poção restaura 200 HP', () {
    final c = Creature.create('folhinha', 100)..hp = 1;
    final healed = min(200, c.maxHp - 1);
    final b = _battle(c)..state.addItem('hyperpotion', 1);

    b.useMedicine(0, 'hyperpotion');

    expect(c.hp, 1 + healed);
  });

  test('Restaurador Total enche o HP e limpa o status', () {
    final c = Creature.create('folhinha', 20)
      ..hp = 1
      ..status = Status.poison;
    final b = _battle(c)..state.addItem('fullrestore', 1);

    b.useMedicine(0, 'fullrestore');

    expect(c.hp, c.maxHp);
    expect(c.status, Status.none);
    expect(b.state.itemCount('fullrestore'), 0);
  });
}
