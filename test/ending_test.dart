import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('hall da fama e créditos abrem e fecham na pilha de telas', () {
    final ctrl = GameController();
    expect(ctrl.endingOpen, isFalse);
    ctrl.openEnding();
    expect(ctrl.endingOpen, isTrue);
    expect(ctrl.screens.top, AppScreen.hallOfFame);
    ctrl.showCredits();
    expect(ctrl.screens.top, AppScreen.credits);
    ctrl.closeEnding();
    expect(ctrl.endingOpen, isFalse);
    expect(ctrl.screens.top, AppScreen.title);
  });

  test('finishLeague grava Hall com nível/data e é idempotente', () {
    final ctrl = GameController();
    ctrl.state.team.add(Creature.create('brasito', 12));
    ctrl.state.badges = 3;

    ctrl.finishLeague();
    expect(ctrl.state.flags, contains('champion'));
    expect(ctrl.state.flags, contains('ending'));
    expect(ctrl.state.hallOfFame, hasLength(1));

    final hall = ctrl.state.hallOfFame.last;
    expect(hall['date'], isNotEmpty);
    final team = hall['team'] as List;
    expect(team, hasLength(1));
    expect(team.first['species'], 'brasito');
    expect(team.first['level'], 12);

    ctrl.finishLeague();
    expect(ctrl.state.hallOfFame, hasLength(1));
  });

  test('save antigo com champion mantém Hall e libera raros', () {
    final state = GameState.newGame();
    state.flags.add('champion');
    state.badges = 3;
    state.hallOfFame.add({
      'name': 'ANTIGO',
      'team': ['brasito'],
      'badges': 2,
      'time': '00:10',
    });

    final decoded =
        jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>;
    final loaded = GameState.fromJson(decoded);

    expect(loaded.flags, contains('champion'));
    expect(loaded.hallOfFame, hasLength(1));
    expect(loaded.hallOfFame.last['team'], ['brasito']);
    expect(
      Data.encounters['rare_route1']!
          .unlockedBy(loaded.flags, badges: loaded.badgeCount),
      isTrue,
    );
  });
}
