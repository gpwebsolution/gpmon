import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/ruleset.dart';

/// Sequência de checagens de captura (0..65535); demais rolagens neutras.
class _CaptureRandom implements Random {
  _CaptureRandom(this.checks);

  final List<int> checks;
  var _next = 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.9;

  @override
  int nextInt(int max) {
    if (max == 65536) {
      return _next < checks.length ? checks[_next++] : 0;
    }
    return 0;
  }
}

Creature _player() => Creature(
      speciesId: 'brasito',
      level: 100,
      xp: 0,
      hp: 500,
      moves: [MoveSlot('treino', Data.moves['treino']!.pp)],
      ivHp: 31,
      ivAtk: 31,
      ivDef: 31,
      ivSpAtk: 31,
      ivSpDef: 31,
      ivSpd: 31,
    )..hp = 500;

Creature _enemy({Status status = Status.none}) {
  final c = Creature(
    speciesId: 'brasito',
    level: 8,
    xp: 0,
    hp: 500,
    moves: [MoveSlot('treino', Data.moves['treino']!.pp)],
    ivHp: 31,
    ivAtk: 31,
    ivDef: 31,
    ivSpAtk: 31,
    ivSpDef: 31,
    ivSpd: 31,
  );
  c.hp = c.maxHp;
  c.status = status;
  return c;
}

Battle _battle(Creature enemy, Random rng) {
  final p = _player();
  final s = GameState.newGame()
    ..team.add(p)
    ..items['ball'] = 1
    ..items['ball_ultra'] = 1
    ..items['ball_master'] = 1;
  return Battle(
    playerTeam: s.team,
    enemyTeam: [enemy],
    state: s,
    rng: rng,
    ruleset: gen3Ruleset,
  );
}

int _shakes(List<BattleEvent> ev) =>
    ev.firstWhere((e) => e.kind == EvKind.shake).value;

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('Gen 3: 4 checagens, 0–3 balanços e captura no fim', () {
    final cases = <(List<int>, int, bool)>[
      ([65535], 0, false),
      ([0, 65535], 1, false),
      ([0, 0, 65535], 2, false),
      ([0, 0, 0, 65535], 3, false),
      ([0, 0, 0, 0], 3, true),
    ];
    for (final (checks, shakes, caught) in cases) {
      final enemy = _enemy();
      final b = _battle(enemy, _CaptureRandom(checks));
      final ev = b.useBall('ball');
      expect(_shakes(ev), shakes, reason: '$checks');
      expect(ev.any((e) => e.kind == EvKind.caught), caught, reason: '$checks');
      expect(b.captured != null, caught, reason: '$checks');
    }
  });

  test('Gen 3: status sono dobra a chance e muda os balanços', () {
    final regular = _battle(_enemy(), _CaptureRandom([35000, 65535]));
    final evRegular = regular.useBall('ball');
    expect(_shakes(evRegular), 0);

    final asleep =
        _battle(_enemy(status: Status.sleep), _CaptureRandom([35000, 65535]));
    final evSleep = asleep.useBall('ball');
    expect(_shakes(evSleep), 1);
  });

  test('Gen 3: Ultra Esfera tem bônus maior que a Esfera', () {
    final poke = _battle(_enemy(), _CaptureRandom([35000, 65535]));
    expect(_shakes(poke.useBall('ball')), 0);

    final ultra = _battle(_enemy(), _CaptureRandom([35000, 65535]));
    expect(_shakes(ultra.useBall('ball_ultra')), 1);
  });

  test('Gen 3: Esfera Mestra captura sempre', () {
    final b = _battle(_enemy(), _CaptureRandom([]));
    final ev = b.useBall('ball_master');
    expect(b.captured, isNotNull);
    expect(b.over, isTrue);
    expect(_shakes(ev), 3);
    expect(ev.any((e) => e.kind == EvKind.caught), isTrue);
  });
}
