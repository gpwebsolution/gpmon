import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/ui/crash_screen.dart';

void main() {
  final copied = <String>[];

  setUp(() {
    copied.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add((call.arguments as Map)['text'] as String);
      }
      return null;
    });
  });

  tearDown(() {
    CrashScreen.logReader = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('mostra mensagem e copia o log', (tester) async {
    CrashScreen.logReader = () async => 'boom-log\n#0 origem';

    await tester.pumpWidget(const CrashApp(message: 'falha amigável'));
    expect(find.text('falha amigável'), findsOneWidget);

    await tester.tap(find.byKey(const Key('crash-copy')));
    await tester.pump();
    await tester.pump();

    expect(copied.single, contains('boom-log'));
    expect(find.text('LOG COPIADO'), findsOneWidget);
  });

  testWidgets('sem log copia a mensagem da tela', (tester) async {
    CrashScreen.logReader = () async => null;

    await tester.pumpWidget(const CrashApp(message: 'só a mensagem'));

    await tester.tap(find.byKey(const Key('crash-copy')));
    await tester.pump();
    await tester.pump();

    expect(copied.single, 'só a mensagem');
  });
}
