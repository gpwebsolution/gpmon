import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/audio.dart';
import 'package:gpmon/game/audio/audio_backend.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/key_bindings.dart';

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

GameController _controller() {
  final ctrl = GameController()..newGame();
  ctrl.game!.overlays.addEntry('pause', (_, __) => const SizedBox.shrink());
  return ctrl;
}

Future<void> _settle() async {
  for (var i = 0; i < 3; i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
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

  setUp(() async {
    await AudioService.instance.setMuted(false);
  });

  test('START e SELECT não são direções', () {
    expect(Btn.start.isDir, isFalse);
    expect(Btn.select.isDir, isFalse);
    expect(Btn.start.dir, isNull);
    expect(Btn.select.dir, isNull);
    expect(Btn.a.isDir, isFalse);
    expect(Btn.up.isDir, isTrue);
  });

  test('teclado mapeia P para START e Shift para SELECT', () {
    final bindings = KeyBindings.fromOptions({});

    expect(bindings.buttonFor(LogicalKeyboardKey.keyP), Btn.start);
    expect(bindings.buttonFor(LogicalKeyboardKey.shiftLeft), Btn.select);
    expect(bindings.buttonFor(LogicalKeyboardKey.shiftRight), Btn.select);
    expect(bindings.labelFor(Btn.start), 'P');
    expect(bindings.labelFor(Btn.select), 'SHIFT');
  });

  test('InputRouter entrega START/SELECT ao mundo sem repetição', () {
    final input = InputRouter();
    final pressed = <Btn>[];
    input.onWorldPress = pressed.add;

    input.down(Btn.start);
    input.up(Btn.start);
    input.down(Btn.select);
    input.up(Btn.select);

    expect(pressed, [Btn.start, Btn.select]);
  });

  test('InputRouter prioriza a tela de UI ativa', () {
    final input = InputRouter();
    final world = <Btn>[];
    final ui = <Btn>[];
    input.onWorldPress = world.add;
    input.push(ui.add);

    input.down(Btn.start);

    expect(world, isEmpty);
    expect(ui, [Btn.start]);
  });

  test('START abre a pausa e não empilha enquanto modal', () {
    final ctrl = _controller();
    addTearDown(ctrl.dispose);

    expect(ctrl.screens.top, AppScreen.overworld);
    ctrl.input.down(Btn.start);
    ctrl.input.up(Btn.start);

    expect(ctrl.screens.top, AppScreen.menu);
    expect(ctrl.game!.overlays.isActive('pause'), isTrue);

    ctrl.input.down(Btn.start);
    ctrl.input.up(Btn.start);
    expect(ctrl.screens.top, AppScreen.menu);

    ctrl.closePause();
    expect(ctrl.screens.top, AppScreen.overworld);
    expect(ctrl.game!.overlays.isActive('pause'), isFalse);
  });

  test('tecla P mapeada também abre a pausa', () {
    final ctrl = _controller();
    addTearDown(ctrl.dispose);
    final btn = KeyBindings.fromOptions(ctrl.state.options).buttonFor(
      LogicalKeyboardKey.keyP,
    );

    ctrl.input.down(btn!);
    ctrl.input.up(btn);

    expect(ctrl.screens.top, AppScreen.menu);
  });

  test('SELECT alterna o som e grava a opção', () async {
    final ctrl = _controller();
    addTearDown(ctrl.dispose);
    await _settle();

    expect(ctrl.muted, isFalse);
    expect(ctrl.state.options['sound'], isNot(false));

    ctrl.input.down(Btn.select);
    ctrl.input.up(Btn.select);
    await _settle();

    expect(ctrl.muted, isTrue);
    expect(ctrl.state.options['sound'], isFalse);
    expect(ctrl.screens.top, AppScreen.overworld,
        reason: 'SELECT não deve abrir a pausa');

    ctrl.input.down(Btn.select);
    ctrl.input.up(Btn.select);
    await _settle();

    expect(ctrl.muted, isFalse);
    expect(ctrl.state.options['sound'], isTrue);
  });

  test('tecla Shift mapeada também alterna o som', () async {
    final ctrl = _controller();
    addTearDown(ctrl.dispose);
    await _settle();
    final btn = KeyBindings.fromOptions(ctrl.state.options)
        .buttonFor(LogicalKeyboardKey.shiftLeft);

    ctrl.input.down(btn!);
    ctrl.input.up(btn);
    await _settle();

    expect(ctrl.muted, isTrue);
    expect(ctrl.screens.top, AppScreen.overworld);
  });
}
