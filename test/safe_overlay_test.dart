import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/crash_log.dart';
import 'package:gpmon/ui/crash_screen.dart';
import 'package:gpmon/ui/safe_overlay.dart';

class _Boom extends StatelessWidget {
  const _Boom();

  @override
  Widget build(BuildContext context) => throw StateError('boom');
}

void main() {
  late ErrorWidgetBuilder original;
  late Directory dir;

  setUp(() {
    original = ErrorWidget.builder;
    ErrorWidget.builder = SafeOverlay.errorWidgetBuilder;
    CrashLog.reset();
    dir = Directory.systemTemp.createTempSync('gpmon_safe_');
    CrashLog.overrideDir = dir;
  });

  tearDown(() {
    ErrorWidget.builder = original;
    CrashLog.reset();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  testWidgets('erro fora de overlay cai na tela de crash', (tester) async {
    await tester.pumpWidget(MaterialApp(home: const _Boom()));
    await tester.pump();
    expect(tester.takeException(), isA<StateError>());
    expect(find.byType(CrashScreen), findsOneWidget);
  });

  testWidgets('erro dentro de SafeOverlay é isolado e reportado uma vez',
      (tester) async {
    final errors = <Object>[];
    await tester.pumpWidget(MaterialApp(
      home: SafeOverlay(
        label: 'teste',
        onError: (e, st) => errors.add(e),
        child: const _Boom(),
      ),
    ));
    await tester.pump();
    expect(tester.takeException(), isA<StateError>());
    await tester.pump();
    expect(find.byType(CrashScreen), findsNothing);
    expect(find.byType(SizedBox), findsWidgets);
    expect(errors, hasLength(1));
  });

  test('três falhas seguidas de UI fecham modais e voltam ao mundo', () {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.screens.resetTo(AppScreen.overworld);
    ctrl.showDialog(const ['x']);
    expect(ctrl.screens.top, AppScreen.dialog);
    ctrl.recoverFromError();
    expect(ctrl.screens.top, AppScreen.overworld);
    ctrl.screens.push(AppScreen.menu);
    ctrl.recoverFromError();
    expect(ctrl.screens.top, AppScreen.overworld);
    ctrl.screens.push(AppScreen.shop);
    ctrl.recoverFromError();
    expect(ctrl.screens.top, AppScreen.overworld);
    expect(ctrl.dialog, isNull);
  });
}
