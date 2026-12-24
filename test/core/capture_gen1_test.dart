import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/capture_gen1.dart';
import 'package:gpmon/core/rng.dart';

void main() {
  test('Master Ball sempre captura, sem consumir RNG', () {
    final result = CaptureGen1.attempt(
      ball: BallType.master,
      currentHp: 100,
      maxHp: 100,
      catchRate: 3,
      status: CaptureStatus.none,
      rng: FixedGameRng(const []),
    );
    expect(result.captured, isTrue);
    expect(result.shakes, 3);
  });

  test('batalha de treinador bloqueia a bola', () {
    final result = CaptureGen1.attempt(
      ball: BallType.poke,
      currentHp: 100,
      maxHp: 100,
      catchRate: 255,
      status: CaptureStatus.none,
      rng: FixedGameRng(const []),
      trainerBattle: true,
    );
    expect(result.captured, isFalse);
    expect(result.blockedByTrainer, isTrue);
  });

  test('sono garante a captura quando Rand1 < 25', () {
    final result = CaptureGen1.attempt(
      ball: BallType.poke,
      currentHp: 100,
      maxHp: 100,
      catchRate: 45,
      status: CaptureStatus.sleep,
      rng: FixedGameRng([0]),
    );
    expect(result.captured, isTrue);
    expect(result.shakes, 3);
  });

  test('Great Ball reamostra valores acima de 200', () {
    final result = CaptureGen1.attempt(
      ball: BallType.great,
      currentHp: 100,
      maxHp: 100,
      catchRate: 255,
      status: CaptureStatus.none,
      rng: FixedGameRng([201, 200, 0]),
    );
    expect(result.captured, isTrue);
  });

  test('Ultra Ball reamostra valores acima de 150', () {
    final result = CaptureGen1.attempt(
      ball: BallType.ultra,
      currentHp: 100,
      maxHp: 100,
      catchRate: 255,
      status: CaptureStatus.none,
      rng: FixedGameRng([151, 150, 0]),
    );
    expect(result.captured, isTrue);
  });

  test('falha calcula balanços conforme limiares 10/30/70', () {
    final result = CaptureGen1.attempt(
      ball: BallType.poke,
      currentHp: 100,
      maxHp: 100,
      catchRate: 45,
      status: CaptureStatus.none,
      rng: FixedGameRng([255]),
    );
    expect(result.captured, isFalse);
    // X=85, Y=17 → Z=5 → 0 balanços.
    expect(result.shakes, 0);
  });

  test('HP baixo pode forçar captura automática (W > 255)', () {
    final result = CaptureGen1.attempt(
      ball: BallType.poke,
      currentHp: 25,
      maxHp: 100,
      catchRate: 255,
      status: CaptureStatus.none,
      rng: FixedGameRng([0]),
    );
    expect(result.captured, isTrue);
  });

  test('catch rate baixo falha antes de sortear Rand2', () {
    // Se consumisse Rand2, a fila ficaria vazia e lançaria StateError.
    final result = CaptureGen1.attempt(
      ball: BallType.poke,
      currentHp: 100,
      maxHp: 100,
      catchRate: 3,
      status: CaptureStatus.none,
      rng: FixedGameRng([100]),
    );
    expect(result.captured, isFalse);
    expect(result.shakes, 0);
  });
}
