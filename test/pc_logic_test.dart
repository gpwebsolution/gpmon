import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/pc_logic.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  Creature mon(String id, int level) => Creature.create(id, level);

  test('não deposita a única criatura do time', () {
    final s = GameState.newGame()..team.add(mon('bulbasaur', 5));
    final r = PcLogic(s).deposit(0);
    expect(r.ok, isFalse);
    expect(r.message, contains('ao menos um POKéMON'));
    expect(s.team, hasLength(1));
  });

  test('não deposita a última criatura saudável', () {
    final s = GameState.newGame();
    s.team.add(mon('bulbasaur', 5));
    final ferido = mon('squirtle', 5)..hp = 0;
    s.team.add(ferido);
    final r = PcLogic(s).deposit(0);
    expect(r.ok, isFalse);
    expect(s.team, hasLength(2));
  });

  test('deposita quando há outra criatura saudável', () {
    final s = GameState.newGame();
    s.team.add(mon('bulbasaur', 5));
    s.team.add(mon('squirtle', 5));
    final r = PcLogic(s).deposit(0);
    expect(r.ok, isTrue);
    expect(s.team, hasLength(1));
    expect(s.boxes[0], hasLength(1));
    expect(s.currentBox, 0);
  });

  test('caixa cheia pula para a próxima com espaço', () {
    final s = GameState.newGame();
    s.team.add(mon('bulbasaur', 5));
    s.team.add(mon('squirtle', 5));
    for (var i = 0; i < GameState.boxSize; i++) {
      s.boxes[0].add(mon('caterpie', 3));
    }
    final r = PcLogic(s).deposit(0);
    expect(r.ok, isTrue);
    expect(s.currentBox, 1);
    expect(s.boxes[1], hasLength(1));
  });

  test('retirar respeita o limite de 6 e volta para o time', () {
    final s = GameState.newGame();
    s.boxes[0].add(mon('caterpie', 4));
    final logic = PcLogic(s);
    final r = logic.withdraw(0);
    expect(r.ok, isTrue);
    expect(s.team.first.speciesId, 'caterpie');
    expect(s.boxes[0], isEmpty);

    for (var i = 0; i < 5; i++) {
      s.team.add(mon('squirtle', 4));
    }
    s.boxes[1].add(mon('bulbasaur', 4));
    final full = logic.withdraw(0, boxIndex: 1);
    expect(full.ok, isFalse);
    expect(full.message, contains('6'));
  });

  test('trocar caixa gira de 12 para 1 e vice-versa', () {
    final s = GameState.newGame()..currentBox = 11;
    final logic = PcLogic(s);
    logic.switchBox(1);
    expect(s.currentBox, 0);
    logic.switchBox(-1);
    expect(s.currentBox, 11);
  });

  test('soltar remove da caixa', () {
    final s = GameState.newGame();
    s.boxes[2].add(mon('squirtle', 3));
    s.currentBox = 2;
    final r = PcLogic(s).release(0);
    expect(r.ok, isTrue);
    expect(s.boxes[2], isEmpty);
  });

  test('caixas persistem no save', () {
    final s = GameState.newGame();
    s.team.add(mon('bulbasaur', 6));
    s.team.add(mon('squirtle', 6));
    PcLogic(s).deposit(1);
    final r = GameState.fromJson(s.toJson());
    expect(r.boxes[0].single.speciesId, 'squirtle');
    expect(r.currentBox, 0);
  });
}
