import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/dex_logic.dart';
import 'package:gpmon/game/models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('lista completa em ordem estável com numeração 001…N', () {
    final entries = buildDex(GameState.newGame());
    expect(entries.length, Data.species.length);
    expect(entries.first.label, '001');
    expect(entries.last.label, Data.species.length.toString().padLeft(3, '0'));
    expect(entries.map((e) => e.number).toList(),
        List<int>.generate(Data.species.length, (i) => i + 1));
    expect(entries.first.species.id, 'bulbasaur');
    expect(entries.last.species.id, 'mew');
  });

  test('visto e capturado são estados distintos', () {
    final s = GameState.newGame()
      ..registerSeen('squirtle')
      ..registerCaught('caterpie');
    final entries = buildDex(s);
    final squirtle = entries.firstWhere((e) => e.species.id == 'squirtle');
    final caterpie = entries.firstWhere((e) => e.species.id == 'caterpie');
    final bulbasaur = entries.firstWhere((e) => e.species.id == 'bulbasaur');
    expect(squirtle.status, DexStatus.seen);
    expect(caterpie.status, DexStatus.caught);
    expect(bulbasaur.status, DexStatus.unknown);
    expect(dexSeenCount(s), 2);
    expect(dexCaughtCount(s), 1);
  });

  test('capturado também conta como visto', () {
    final s = GameState.newGame()..dexCaught.add('bulbasaur');
    final entries = buildDex(s);
    final bulbasaur = entries.firstWhere((e) => e.species.id == 'bulbasaur');
    expect(bulbasaur.seen, isTrue);
    expect(bulbasaur.caught, isTrue);
  });
}
