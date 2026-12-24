import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/ui/back_handler.dart';
import 'package:gpmon/ui/title_screen.dart';

class _FakeBackend implements AudioBackend {
  @override
  Future<void> init({required int sfxVoices}) async {}

  @override
  Future<void> preload(Iterable<String> assets) async {}

  @override
  Future<void> playBgm(String asset,
      {String? intro, required double volume, required bool loop}) async {}

  @override
  Future<void> stopBgm() async {}

  @override
  Future<void> pauseBgm() async {}

  @override
  Future<void> resumeBgm() async {}

  @override
  Future<void> setBgmVolume(double value) async {}

  @override
  Future<void> fadeBgmTo(double value, int milliseconds) async {}

  @override
  Future<void> playSfx(int voice, String asset,
      {required double volume, required bool loop}) async {}

  @override
  Future<void> stopSfx(int voice) async {}

  @override
  Future<void> stopAllSfx() async {}

  @override
  Future<void> playJingle(String asset, {required double volume}) async {}

  @override
  Future<void> stopJingle() async {}

  @override
  Future<void> dispose() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await AudioService.instance.init(
      backend: _FakeBackend(),
      manifest: const AudioManifest({}),
      loadPrefs: false,
    );
  });

  setUp(() {
    Data.language = languagePt;
  });

  testWidgets('Voltar do sistema é interceptado sem fechar o app',
      (tester) async {
    var backs = 0;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: BackHandler(
        onBack: () => backs++,
        child: const Scaffold(body: Text('jogo')),
      ),
    ));

    await tester.binding.handlePopRoute();
    await tester.pump();

    expect(backs, 1);
    expect(find.text('jogo'), findsOneWidget);
  });

  testWidgets('Voltar no título pede confirmação e B cancela', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: TitleScreen(ctrl: ctrl)));
    await tester.pump();

    expect(find.text('SAIR DO JOGO?'), findsNothing);

    ctrl.input.down(Btn.b);
    await tester.pump();
    expect(find.text('SAIR DO JOGO?'), findsOneWidget);

    ctrl.input.down(Btn.b);
    await tester.pump();
    expect(find.text('SAIR DO JOGO?'), findsNothing);
  });

  testWidgets('confirmação de saída responde a cima/baixo e A', (tester) async {
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: TitleScreen(ctrl: ctrl)));
    await tester.pump();

    ctrl.input.down(Btn.b);
    await tester.pump();
    expect(find.text('SAIR DO JOGO?'), findsOneWidget);

    // NÃO é o padrão; sobe para SIM e volta para NÃO, então A cancela.
    ctrl.input.down(Btn.up);
    await tester.pump();
    ctrl.input.down(Btn.down);
    await tester.pump();
    ctrl.input.down(Btn.a);
    await tester.pump();

    expect(find.text('SAIR DO JOGO?'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SIM pede ao sistema para sair do app', (tester) async {
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));

    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false, home: TitleScreen(ctrl: ctrl)));
    await tester.pump();

    ctrl.input.down(Btn.b);
    await tester.pump();
    ctrl.input.down(Btn.up); // NÃO -> SIM
    await tester.pump();
    ctrl.input.down(Btn.a);
    await tester.pump();

    expect(calls.any((c) => c.method == 'SystemNavigator.pop'), isTrue);
  });
}
