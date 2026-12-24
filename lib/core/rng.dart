/// RNG determinístico do jogo.
///
/// Toda aleatoriedade de regra (dano, crítico, captura, DVs, IA) deve passar
/// por [GameRng] com seed, para que testes e replays sejam reproduzíveis.
library;

import 'dart:math';

// Contrato de sorteio usado pelo jogo e pelos testes.
abstract class GameRng {
  /// Inteiro em `[0, max)`.
  int nextInt(int max);

  /// Real em `[0, 1)`.
  double nextDouble();

  /// Deriva um RNG independente e determinístico a partir deste.
  GameRng fork(int salt);
}

// Gerador real: mesma semente produz sempre a mesma sequência.
class SeededGameRng implements GameRng {
  SeededGameRng(this.seed) : _random = Random(seed);

  final int seed;
  final Random _random;

  @override
  int nextInt(int max) {
    // max precisa ser positivo; senão lança erro explicativo.
    if (max <= 0) {
      throw ArgumentError.value(max, 'max', 'deve ser > 0');
    }
    return _random.nextInt(max);
  }

  @override
  double nextDouble() => _random.nextDouble();

  @override
  // Mistura semente e salt para criar um fluxo aleatório separado.
  GameRng fork(int salt) =>
      SeededGameRng((seed ^ (salt * 0x9E3779B1)) & 0x7FFFFFFF);
}

/// RNG de teste com fila fixa; falha se a fila acabar.
// Gerador de teste que devolve valores predeterminados, em ordem.
class FixedGameRng implements GameRng {
  FixedGameRng(List<int> values) : _values = List<int>.of(values);

  final List<int> _values;
  int _cursor = 0;

  @override
  int nextInt(int max) {
    if (_cursor >= _values.length) {
      throw StateError('FixedGameRng esgotado (max=$max)');
    }
    final value = _values[_cursor++];
    if (value < 0 || value >= max) {
      throw StateError('valor $value fora de [0, $max)');
    }
    return value;
  }

  @override
  // Converte o valor fixo em uma fração entre 0 e 1.
  double nextDouble() => nextInt(1 << 20) / (1 << 20);

  @override
  GameRng fork(int salt) => FixedGameRng(List<int>.of(_values));
}
