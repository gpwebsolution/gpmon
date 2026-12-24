import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/name_entry.dart';

void main() {
  test('cursor começa em A e respeita o limite de 7 caracteres', () {
    final e = NameEntry();
    expect(e.cursorChar, 'A');
    expect(e.canConfirm, isFalse);

    for (var i = 0; i < 10; i++) {
      e.press();
    }
    expect(e.text, 'AAAAAAA');
    expect(e.atMax, isTrue);
    expect(e.press(), NameEntryCommand.none);
    expect(e.text.length, nameMaxLength);
  });

  test('navega em grade, troca página e usa a linha de ações', () {
    final e = NameEntry();
    e.press();
    expect(e.text, 'A');

    // Desce até a linha de ações; o cursor cai em OK.
    for (var i = 0; i < 5; i++) {
      e.move(1, 0);
    }
    expect(e.actionRow, isTrue);
    expect(e.action, 3);
    expect(e.press(), NameEntryCommand.ok);

    // OK com texto só de espaços não confirma.
    final blank = NameEntry();
    blank.move(1, 0);
    for (var i = 0; i < 5; i++) {
      blank.move(1, 0);
    }
    blank.move(0, 1); // OK -> PÁGINA -> ESPAÇO
    blank.move(0, 1); // ESPAÇO
    expect(blank.action, 1);
    blank.press();
    expect(blank.text, ' ');
    expect(blank.canConfirm, isFalse);
    expect(blank.press(), NameEntryCommand.space);
    expect(blank.text, '  ');

    // Volta para a grade e troca para minúsculas.
    blank.move(-1, 0);
    expect(blank.actionRow, isFalse);
    blank.move(-1, 0);
    for (var i = 0; i < 5; i++) {
      blank.move(1, 0);
    }
    blank.move(0, 1); // OK -> PÁGINA
    expect(blank.action, 0);
    expect(blank.press(), NameEntryCommand.page);
    expect(blank.page, 1);
    expect(blank.cursorChar, blank.cursorChar.toLowerCase());
  });

  test('SELECT alterna a página e START leva o cursor ao OK', () {
    final e = NameEntry();
    e.move(1, 0);
    e.move(0, 1); // muda a coluna dentro da grade
    e.cyclePage();
    expect(e.page, 1);
    expect(e.actionRow, isFalse);

    e.focusOk();
    expect(e.actionRow, isTrue);
    expect(e.action, 3);
    expect(e.press(), NameEntryCommand.none);
  });

  test('apagar remove o último caractere e página de símbolos existe', () {
    final e = NameEntry(text: 'AB');
    expect(e.deleteLast(), NameEntryCommand.delete);
    expect(e.text, 'A');
    expect(e.deleteLast(), NameEntryCommand.delete);
    expect(e.deleteLast(), NameEntryCommand.none);

    e
      ..page = 2
      ..row = 0
      ..column = 0;
    expect(e.cursorChar, '0');
    e.press();
    expect(e.text, '0');
  });

  test('todas as páginas têm 6 colunas × 5 linhas', () {
    for (final page in nameCharPages) {
      expect(page.length, nameColumns * 5);
      expect(page.where((c) => c.isEmpty), isEmpty);
    }
  });

  test('startNewGame abre a intro sem criar o mundo', () {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.startNewGame();
    expect(ctrl.screens.top, AppScreen.newGameIntro);
    expect(ctrl.inGame, isFalse);
  });

  test('completeNewGame usa nomes/gênero e mantém opções do título', () {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state.options['colorMode'] = 'gb';
    ctrl.completeNewGame(
      playerName: 'ANA',
      rivalName: 'BIA',
      gender: 'girl',
    );
    expect(ctrl.inGame, isTrue);
    expect(ctrl.state.playerName, 'ANA');
    expect(ctrl.state.rivalName, 'BIA');
    expect(ctrl.state.gender, 'girl');
    expect(ctrl.state.options['colorMode'], 'gb');
  });

  test('gênero persiste no save e escolhe o sprite do herói', () {
    final s = GameState.newGame()
      ..playerName = 'ANA'
      ..rivalName = 'DAVI'
      ..gender = 'girl';
    final back = GameState.fromJson(s.toJson());
    expect(back.gender, 'girl');
    expect(playerSpriteFor(back.gender), 'girl');
    expect(playerSpriteFor('boy'), 'red');

    final raw = s.toJson()..remove('gender');
    expect(GameState.fromJson(raw).gender, 'boy');
  });
}
