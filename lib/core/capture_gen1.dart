/// Captura da Gen 1.
///
/// Fonte: `engine/items/item_effects.asm` (`ItemUseBall`) do pret/pokered.
library;

import 'rng.dart';

enum BallType { poke, great, ultra, master }

enum CaptureStatus { none, burn, paralysis, poison, sleep, freeze }

class CaptureResult {
  const CaptureResult({
    required this.captured,
    required this.shakes,
    this.blockedByTrainer = false,
  });

  final bool captured;

  /// 0–3 balanços quando a captura falha.
  final int shakes;

  final bool blockedByTrainer;
}

class CaptureGen1 {
  const CaptureGen1._();

  static CaptureResult attempt({
    required BallType ball,
    required int currentHp,
    required int maxHp,
    required int catchRate,
    required CaptureStatus status,
    required GameRng rng,
    bool trainerBattle = false,
  }) {
    if (trainerBattle) {
      return const CaptureResult(
        captured: false,
        shakes: 0,
        blockedByTrainer: true,
      );
    }
    if (ball == BallType.master) {
      return const CaptureResult(captured: true, shakes: 3);
    }

    var rand1 = rng.nextInt(256);
    if (ball == BallType.great) {
      while (rand1 > 200) {
        rand1 = rng.nextInt(256);
      }
    } else if (ball == BallType.ultra) {
      while (rand1 > 150) {
        rand1 = rng.nextInt(256);
      }
    }

    final statusValue = _statusValue(status);
    if (rand1 < statusValue) {
      return const CaptureResult(captured: true, shakes: 3);
    }
    final adjusted = rand1 - statusValue;

    final ballFactor = ball == BallType.great ? 8 : 12;
    final hpDivisor = (currentHp ~/ 4) < 1 ? 1 : currentHp ~/ 4;
    final w = ((maxHp * 255) ~/ ballFactor) ~/ hpDivisor;
    final autoCapture = w > 255;
    final x = w > 255 ? 255 : w;

    if (adjusted > catchRate) {
      return _failedShakes(
        x: x,
        catchRate: catchRate,
        ball: ball,
        status: status,
      );
    }
    if (autoCapture) {
      return const CaptureResult(captured: true, shakes: 3);
    }
    final rand2 = rng.nextInt(256);
    if (rand2 <= x) {
      return const CaptureResult(captured: true, shakes: 3);
    }
    return _failedShakes(
      x: x,
      catchRate: catchRate,
      ball: ball,
      status: status,
    );
  }

  static CaptureResult _failedShakes({
    required int x,
    required int catchRate,
    required BallType ball,
    required CaptureStatus status,
  }) {
    final ballFactor2 = switch (ball) {
      BallType.poke => 255,
      BallType.great => 200,
      BallType.ultra => 150,
      BallType.master => 255,
    };
    final y = (catchRate * 100) ~/ ballFactor2;
    final status2 = switch (status) {
      CaptureStatus.none => 0,
      CaptureStatus.burn ||
      CaptureStatus.paralysis ||
      CaptureStatus.poison =>
        5,
      CaptureStatus.sleep || CaptureStatus.freeze => 10,
    };

    int shakes;
    if (y > 255) {
      shakes = 3;
    } else {
      final z = ((x * y) ~/ 255) + status2;
      if (z < 10) {
        shakes = 0;
      } else if (z < 30) {
        shakes = 1;
      } else if (z < 70) {
        shakes = 2;
      } else {
        shakes = 3;
      }
    }
    return CaptureResult(captured: false, shakes: shakes);
  }

  static int _statusValue(CaptureStatus status) => switch (status) {
        CaptureStatus.none => 0,
        CaptureStatus.burn ||
        CaptureStatus.paralysis ||
        CaptureStatus.poison =>
          12,
        CaptureStatus.sleep || CaptureStatus.freeze => 25,
      };
}
