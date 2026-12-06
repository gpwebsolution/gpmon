import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

Battle _battle({
  bool trainer = false,
  bool rare = false,
  bool shiny = false,
  List<Creature>? team,
  int seed = 1,
}) {
  final s = GameState.newGame();
  s.team.addAll(team ?? [Creature.create('brasito', 8)]);
  return Battle(
    playerTeam: s.team,
    enemyTeam: [Creature.create('folhinha', 4, shiny: shiny)],
    state: s,
    isTrainer: trainer,
    trainerName: trainer ? 'Caio' : '',
    trainerSprite: trainer ? 'trainer_youngster' : '',
    rareWild: rare,
    rng: Random(seed),
  );
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('treinadores.json define sprite de batalha', () {
    expect(Data.trainers['rival']!.sprite, 'trainer_rival');
    expect(Data.trainers['caio']!.sprite, 'trainer_youngster');
    expect(Data.trainers['lider']!.sprite, 'trainer_leader_rock');
  });

  test('treinador entra antes das mensagens e envia a criatura', () {
    final b = _battle(trainer: true);
    final ev = b.start();
    expect(ev.first.kind, EvKind.trainerIn);
    expect(ev.first.sprite, 'trainer_youngster');
    expect(ev[1].kind, EvKind.msg);
    expect(ev[1].text, contains('quer lutar'));
    expect(ev.where((e) => e.kind == EvKind.sendOut).length, 2);
  });

  test('encontro selvagem não anuncia treinador', () {
    final ev = _battle().start();
    expect(ev.any((e) => e.kind == EvKind.trainerIn), isFalse);
    expect(ev.where((e) => e.kind == EvKind.sendOut).length, 2);
  });

  test('encontro raro anuncia CRIATURA RARA', () {
    final ev = _battle(rare: true).start();
    final texts = [
      for (final e in ev)
        if (e.kind == EvKind.msg) e.text
    ];
    expect(texts, contains('CRIATURA RARA!'));
    expect(ev.where((e) => e.kind == EvKind.sendOut).length, 2);
  });

  test('batalha carrega o contexto de fundo do mapa', () {
    expect(_battle().battleBg, 'grass');
  });

  test('encontro brilhante emite evento shiny e anuncia', () {
    final ev = _battle(shiny: true).start();
    final shinyIdx = ev.indexWhere((e) => e.kind == EvKind.shiny);
    expect(shinyIdx, greaterThanOrEqualTo(0));
    final msgIdx = ev.indexWhere(
        (e) => e.kind == EvKind.msg && e.text == 'CRIATURA BRILHANTE!');
    expect(msgIdx, greaterThan(shinyIdx));
    final enemySend =
        ev.firstWhere((e) => e.kind == EvKind.sendOut && e.side == Side.enemy);
    expect(enemySend.shiny, isTrue);
  });

  test('troca do jogador emite recall antes de enviar a próxima', () {
    final team = [
      Creature.create('brasito', 10),
      Creature.create('gotinha', 10),
    ];
    final b = _battle(team: team);
    b.start();
    final ev = b.switchTo(1);
    expect(ev.first.kind, EvKind.recall);
    expect(ev.first.side, Side.player);
    final send = ev.indexWhere((e) => e.kind == EvKind.sendOut);
    expect(send, greaterThan(0));
    expect(ev[send].side, Side.player);
  });
}
