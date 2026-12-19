import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/game/shiny.dart';

class _QueueRandom implements Random {
  final List<int> _values;
  int _index = 0;
  _QueueRandom(this._values);

  @override
  int nextInt(int max) {
    final v = _index < _values.length ? _values[_index++] : 0;
    return v % max;
  }

  @override
  bool nextBool() => nextInt(2) == 1;

  @override
  double nextDouble() => nextInt(1 << 32) / (1 << 32);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  test('shiny é opt-in e desligado por padrão', () {
    final defaults = defaultGameOptions();
    expect(defaults['shinyEnabled'], isFalse);
    expect(shinyOptionEnabled(defaults), isFalse);
    expect(normalizeOptions({'shinyEnabled': 'sim'})['shinyEnabled'], isFalse);
    expect(normalizeOptions({'shiny': true})['shinyEnabled'], isTrue);
    expect(normalizeOptions({'shinyEnabled': true})['shinyEnabled'], isTrue);
    final c = GameController();
    addTearDown(c.dispose);
    expect(c.shinyEnabled, isFalse);
    c.toggleShiny();
    expect(c.shinyEnabled, isTrue);
    expect(c.state.options['shinyEnabled'], isTrue);
    c.toggleShiny();
    expect(c.shinyEnabled, isFalse);
  });

  test('rolagem de shiny usa 1/512 e não consome RNG quando desligada', () {
    expect(shinyOdds, 512);
    final zero = _QueueRandom(List.filled(4, 0));
    expect(rollShiny(zero, enabled: false), isFalse);
    expect(zero._index, 0);
    expect(rollShiny(_QueueRandom([0]), enabled: true), isTrue);
    expect(rollShiny(_QueueRandom([511]), enabled: true), isFalse);
    expect(rollShiny(_QueueRandom([512]), enabled: true), isTrue);
  });

  test('encontro selvagem só é shiny com a opção ligada', () {
    final off = GameController(rng: _QueueRandom(List.filled(32, 0)));
    addTearDown(off.dispose);
    off.state.team.add(Creature.create('bulbasaur', 12));
    off.startWild(Maps.get('route_1'));
    expect(off.battle!.enemyTeam.first.shiny, isFalse);

    final on = GameController(rng: _QueueRandom(List.filled(32, 0)));
    addTearDown(on.dispose);
    on.state.team.add(Creature.create('bulbasaur', 12));
    on.toggleShiny();
    on.startWild(Maps.get('route_1'));
    expect(on.battle!.enemyTeam.first.shiny, isTrue);
    expect(
      on.battle!.enemyTeam.first.spritePalette,
      Data.species[on.battle!.enemyTeam.first.speciesId]!.shinyPalette,
    );
  });

  test('shiny persiste no save v10 e nos eventos de batalha', () {
    final c = Creature.create('pikachu', 10, shiny: true);
    expect(c.shiny, isTrue);
    final enc = c.toJson();
    expect(enc['shiny'], isTrue);
    expect(Creature.fromJson(enc).shiny, isTrue);
    expect(
        Creature.fromJson({'species': 'pikachu', 'level': 5}).shiny, isFalse);

    final state = GameState.newGame()..team.add(c);
    final json = jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>;
    expect(json['saveVersion'], 10);
    final loaded = GameState.fromJson(json);
    expect(loaded.saveVersion, 10);
    expect(loaded.team.single.shiny, isTrue);

    final ev = BattleEvent.sendOut(Side.enemy, c);
    expect(ev.shiny, isTrue);
  });
}
