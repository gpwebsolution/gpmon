import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/rng.dart';
import 'package:gpmon/core/turn_order_gen1.dart';

TurnOrder _decide({
  int playerSpeed = 100,
  int enemySpeed = 100,
  bool playerParalyzed = false,
  bool enemyParalyzed = false,
  bool playerQuickAttack = false,
  bool enemyQuickAttack = false,
  bool playerCounter = false,
  bool enemyCounter = false,
  List<int> rng = const [],
}) {
  return TurnOrderGen1.decide(
    playerSpeed: playerSpeed,
    enemySpeed: enemySpeed,
    playerParalyzed: playerParalyzed,
    enemyParalyzed: enemyParalyzed,
    playerQuickAttack: playerQuickAttack,
    enemyQuickAttack: enemyQuickAttack,
    playerCounter: playerCounter,
    enemyCounter: enemyCounter,
    rng: FixedGameRng(rng),
  );
}

void main() {
  group('TurnOrderGen1', () {
    test('mais rápido age primeiro', () {
      expect(_decide(playerSpeed: 100, enemySpeed: 50), TurnOrder.playerFirst);
      expect(_decide(playerSpeed: 50, enemySpeed: 100), TurnOrder.enemyFirst);
    });

    test('paralisia divide a Velocidade por 4 (mínimo 1)', () {
      expect(
        TurnOrderGen1.effectiveSpeed(100, paralyzed: true),
        25,
      );
      expect(TurnOrderGen1.effectiveSpeed(3, paralyzed: true), 1);
      expect(TurnOrderGen1.effectiveSpeed(0, paralyzed: true), 1);
      expect(TurnOrderGen1.effectiveSpeed(100, paralyzed: false), 100);

      // 100 paralisado (25) perde de 30.
      expect(
        _decide(playerSpeed: 100, enemySpeed: 30, playerParalyzed: true),
        TurnOrder.enemyFirst,
      );
    });

    test('Quick Attack age antes; Counter age depois', () {
      expect(
        _decide(playerSpeed: 10, enemySpeed: 200, playerQuickAttack: true),
        TurnOrder.playerFirst,
      );
      // Quem usa Counter age por último, mesmo sendo mais rápido.
      expect(
        _decide(playerSpeed: 200, enemySpeed: 10, playerCounter: true),
        TurnOrder.enemyFirst,
      );
      expect(
        _decide(playerSpeed: 10, enemySpeed: 200, enemyCounter: true),
        TurnOrder.playerFirst,
      );
      // Quick Attack é checado antes de Counter.
      expect(
        _decide(playerQuickAttack: true, enemyCounter: true),
        TurnOrder.playerFirst,
      );
    });

    test('se ambos têm o mesmo golpe especial, decide a Velocidade', () {
      expect(
        _decide(
          playerSpeed: 120,
          enemySpeed: 80,
          playerQuickAttack: true,
          enemyQuickAttack: true,
        ),
        TurnOrder.playerFirst,
      );
      expect(
        _decide(
          playerSpeed: 80,
          enemySpeed: 120,
          playerCounter: true,
          enemyCounter: true,
        ),
        TurnOrder.enemyFirst,
      );
    });

    test('empate usa BattleRandom < 128', () {
      expect(_decide(rng: const [127]), TurnOrder.playerFirst);
      expect(_decide(rng: const [128]), TurnOrder.enemyFirst);
    });

    test('empate após paralisia dos dois', () {
      expect(
        _decide(
          playerSpeed: 200,
          enemySpeed: 200,
          playerParalyzed: true,
          enemyParalyzed: true,
          rng: const [0],
        ),
        TurnOrder.playerFirst,
      );
    });
  });
}
