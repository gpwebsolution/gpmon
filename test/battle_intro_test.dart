import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

Battle _battle({
  bool trainer = false,
  bool rare = false,
  List<Creature>? team,
  int seed = 1,
}) {
  final s = GameState.newGame();
  s.team.addAll(team ?? [Creature.create('bulbasaur', 8)]);
  return Battle(
    playerTeam: s.team,
    enemyTeam: [Creature.create('caterpie', 4)],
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

  test('trainer_instances.json define sprite de batalha', () {
    expect(Data.trainers['trainer_oaks_lab_4_3']!.sprite, 'sprite_blue');
    expect(Data.trainers['event_beat_route_3_trainer_1']!.sprite,
        'sprite_youngster');
    expect(
        Data.trainers['trainer_pewter_gym_4_1']!.sprite, 'sprite_super_nerd');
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

  test('mensagens de batalha são localizadas em PT e EN', () {
    Data.language = 'en';
    addTearDown(() => Data.language = 'pt');
    final en = _battle().start();
    expect(
      en.any((e) => e.kind == EvKind.msg && e.text.startsWith('A wild ')),
      isTrue,
    );
    Data.language = 'pt';
    final pt = _battle().start();
    expect(
      pt.any(
          (e) => e.kind == EvKind.msg && e.text.contains('selvagem apareceu')),
      isTrue,
    );
  });

  test('encontro raro anuncia a mensagem destacada', () {
    final ev = _battle(rare: true).start();
    final texts = [
      for (final e in ev)
        if (e.kind == EvKind.msg) e.text
    ];
    expect(texts, contains('Um POKéMON raro apareceu!'));
    expect(ev.where((e) => e.kind == EvKind.sendOut).length, 2);
  });

  test('batalha carrega o contexto de fundo do mapa', () {
    expect(_battle().battleBg, 'grass');
  });

  test('troca do jogador emite recall antes de enviar a próxima', () {
    final team = [
      Creature.create('bulbasaur', 10),
      Creature.create('squirtle', 10),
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
