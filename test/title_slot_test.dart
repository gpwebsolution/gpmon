import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/save_storage.dart';
import 'package:gpmon/ui/title_screen.dart';

void main() {
  testWidgets('CONTINUAR abre a lista de 3 slots e B volta', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.hasSave = true;
    ctrl.saveSlots = [
      const SaveSlotInfo(
        slot: 0,
        playerName: 'JOGADOR',
        badges: 2,
        playTimeSeconds: 3720,
        seen: 5,
        owned: 3,
        teamSize: 2,
        money: 5000,
        savedAt: 0,
      ),
      null,
      null,
    ];

    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: TitleScreen(ctrl: ctrl)));

    // Cursor começa em NOVO JOGO; desce para CONTINUAR e confirma.
    ctrl.input.down(Btn.down);
    ctrl.input.down(Btn.a);
    await tester.pump();

    expect(find.text('A CARREGA   B VOLTA'), findsOneWidget);
    expect(find.textContaining('JOGADOR'), findsOneWidget);
    expect(find.textContaining('VAZIO'), findsNWidgets(2));

    ctrl.input.down(Btn.b);
    await tester.pump();

    expect(find.text('A CARREGA   B VOLTA'), findsNothing);
    ctrl.input.reset();
  });

  testWidgets('save v4 é removido e a tela inicial avisa', (tester) async {
    final previous = SaveService.storage;
    SaveService.storage = MemorySaveStorage();
    addTearDown(() => SaveService.storage = previous);
    final old = GameState.newGame().toJson()..['saveVersion'] = 4;
    await SaveService.storage.write(
      'gpmon_save_v2_slot0',
      jsonEncode({'savedAt': 0, 'state': old}),
    );

    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await ctrl.refreshSaves();
    expect(ctrl.hasSave, isFalse);
    expect(SaveService.lastDiscardedSaveVersion, 4);

    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: TitleScreen(ctrl: ctrl)));
    expect(find.textContaining('SAVE ANTIGO INCOMPATÍVEL'), findsOneWidget);
    expect(find.text('v4'), findsOneWidget);

    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(find.textContaining('SAVE ANTIGO INCOMPATÍVEL'), findsNothing);
    expect(
      await SaveService.storage.read('gpmon_save_v2_slot0'),
      isNull,
    );
    expect(await SaveService.hasSave(), isFalse);
    ctrl.input.reset();
  });

  testWidgets('APAGAR SAVE exige confirmação dupla e remove o slot',
      (tester) async {
    final previous = SaveService.storage;
    SaveService.storage = MemorySaveStorage();
    addTearDown(() => SaveService.storage = previous);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await ctrl.saveGame();
    await ctrl.refreshSaves();
    expect(ctrl.hasSave, isTrue);

    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: TitleScreen(ctrl: ctrl)));

    for (var i = 0; i < 3; i++) {
      ctrl.input.down(Btn.down);
    }
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(find.text('A APAGA   B VOLTA'), findsOneWidget);

    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(find.text('APAGAR O SAVE DESTE SLOT?'), findsOneWidget);

    ctrl.input.down(Btn.down);
    ctrl.input.down(Btn.a);
    await tester.pump();
    expect(find.text('TEM CERTEZA? NÃO PODE DESFAZER.'), findsOneWidget);

    await tester.runAsync(() async {
      ctrl.input.down(Btn.a);
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(ctrl.hasSave, isFalse);
    expect(find.text('A APAGA   B VOLTA'), findsNothing);
    ctrl.input.reset();
  });
}
