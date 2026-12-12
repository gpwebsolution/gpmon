import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/rng.dart';

void main() {
  test('SeededGameRng é determinístico por seed', () {
    final a = SeededGameRng(1234);
    final b = SeededGameRng(1234);
    for (var i = 0; i < 50; i++) {
      expect(a.nextInt(256), b.nextInt(256));
    }
  });

  test('seeds diferentes geram sequências diferentes', () {
    final a = SeededGameRng(1);
    final b = SeededGameRng(2);
    final seqA = List.generate(20, (_) => a.nextInt(1000));
    final seqB = List.generate(20, (_) => b.nextInt(1000));
    expect(seqA, isNot(equals(seqB)));
  });

  test('fork deriva RNG determinístico e distinto', () {
    final base = SeededGameRng(7);
    final f1 = base.fork(1);
    final f2 = SeededGameRng(7).fork(1);
    expect(
      List.generate(10, (_) => f1.nextInt(100)),
      List.generate(10, (_) => f2.nextInt(100)),
    );
    final other = SeededGameRng(7).fork(2);
    expect(
      List.generate(10, (_) => other.nextInt(100)),
      isNot(equals(
          List.generate(10, (_) => SeededGameRng(7).fork(1).nextInt(100)))),
    );
  });

  test('FixedGameRng entrega valores em ordem e valida limites', () {
    final rng = FixedGameRng([3, 7, 0]);
    expect(rng.nextInt(10), 3);
    expect(rng.nextInt(10), 7);
    expect(rng.nextInt(10), 0);
    expect(() => rng.nextInt(10), throwsStateError);
    expect(() => FixedGameRng([10]).nextInt(10), throwsStateError);
    expect(() => SeededGameRng(0).nextInt(0), throwsArgumentError);
  });
}
