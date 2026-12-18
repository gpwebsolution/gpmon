import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/ui/fx/timings.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/options_panel.dart';

void main() {
  test('velocidade de texto normaliza e cicla', () {
    expect(normalizeTextSpeed(null), textSpeedMedium);
    expect(normalizeTextSpeed('invalido'), textSpeedMedium);
    expect(nextTextSpeed('medium', 1), textSpeedFast);
    expect(nextTextSpeed('fast', 1), textSpeedSlow);
    expect(nextTextSpeed('slow', -1), textSpeedFast);
    expect(textSpeedLabel('slow'), 'LENTO');
    expect(textSpeedLabel('fast'), 'RÁPIDO');
  });

  test('paleta alterna entre GBC e GB', () {
    expect(normalizeColorMode(null), colorModeGbc);
    expect(normalizeColorMode('gb'), colorModeGb);
    expect(nextColorMode('gbc', 1), colorModeGb);
    expect(nextColorMode('gb', -1), colorModeGbc);
    expect(colorModeLabel('gb'), 'GB');
  });

  test('tela alterna entre PADRÃO (160x144) e AMPLA', () {
    expect(normalizeScreenMode(null), screenModeDefault);
    expect(normalizeScreenMode('invalido'), screenModeDefault);
    expect(nextScreenMode('default', 1), screenModeWide);
    expect(nextScreenMode('wide', 1), screenModeDefault);
    expect(nextScreenMode('default', -1), screenModeWide);
    expect(screenModeLabel('default'), 'PADRÃO');
    expect(screenModeLabel('wide'), 'AMPLA');
  });

  test('volume usa oito passos', () {
    expect(nextVolumeStep(0, -1), 0);
    expect(nextVolumeStep(8, 1), 8);
    expect(nextVolumeStep(4, 1), 5);
    expect(volumeStepValue(4), 0.5);
  });

  test('atraso do texto acompanha a velocidade', () {
    expect(FxTimings.textTypeDelay('fast'), const Duration(milliseconds: 17));
    expect(FxTimings.textTypeDelay('medium'), const Duration(milliseconds: 33));
    expect(FxTimings.textTypeDelay('slow'), const Duration(milliseconds: 50));
  });

  test('opções de acessibilidade normalizam e ciclam', () {
    expect(normalizeTextSize(null), textSizeNormal);
    expect(nextTextSize(textSizeNormal, 1), textSizeLarge);
    expect(textSizeLabel(textSizeLarge), 'GRANDE');
    expect(textScaleFactor(textSizeLarge), 1.12);
    expect(textScaleFactor(textSizeNormal), 1.0);
    expect(contrastLabel(true), 'ALTO');
    expect(contrastLabel(false), 'NORMAL');
    expect(reduceFlashesLabel(true), 'REDUZIDOS');
    expect(reduceFlashesLabel(false), 'NORMAIS');
  });

  test('opções padrão e normalização descartam tipos inválidos', () {
    final defaults = defaultGameOptions();
    expect(defaults['dayNight'], isFalse);
    expect(defaults['weather'], isFalse);
    expect(defaults['language'], languagePt);
    expect(defaults['volumeBgm'], 0.55);

    final normalized = normalizeOptions({
      'textSpeed': 42,
      'colorMode': false,
      'screenMode': 'zoom',
      'dpadSensitivity': 1,
      'textSize': 'huge',
      'language': 99,
      'volumeBgm': 'alto',
      'volumeSfx': 2.5,
      'volumeMaster': -1,
      'vibration': 'sim',
      'dayNight': true,
      'extra': 'mantido',
    });
    expect(normalized['textSpeed'], textSpeedMedium);
    expect(normalized['colorMode'], colorModeGbc);
    expect(normalized['screenMode'], screenModeDefault);
    expect(normalized['dpadSensitivity'], dpadNormal);
    expect(normalized['textSize'], textSizeNormal);
    expect(normalized['language'], languagePt);
    expect(normalized['volumeBgm'], 0.55);
    expect(normalized['volumeSfx'], 1.0);
    expect(normalized['volumeMaster'], 0.0);
    expect(normalized['vibration'], isTrue);
    expect(normalized['dayNight'], isTrue);
    expect(normalized['extra'], 'mantido');
  });

  test('controlador aplica opções no estado', () {
    final c = GameController();
    expect(c.textSpeed, textSpeedMedium);
    c.cycleTextSpeed(1);
    expect(c.textSpeed, textSpeedFast);
    expect(c.state.options['textSpeed'], textSpeedFast);
    c.toggleBattleAnimations();
    expect(c.battleAnimations, isFalse);
    c.cycleColorMode();
    expect(c.colorMode, colorModeGb);
    c.setTextSpeed('lento');
    expect(c.textSpeed, textSpeedMedium);
    expect(c.highContrast, isFalse);
    c.toggleHighContrast();
    expect(c.highContrast, isTrue);
    expect(c.state.options['highContrast'], isTrue);
    expect(c.reduceFlashes, isFalse);
    c.toggleReduceFlashes();
    expect(c.reduceFlashes, isTrue);
    expect(c.state.options['reduceFlashes'], isTrue);
    expect(c.textSize, textSizeNormal);
    c.cycleTextSize(1);
    expect(c.textSize, textSizeLarge);
    expect(c.textScale, 1.12);
  });

  testWidgets('painel de opções cabe na tela e responde ao input',
      (tester) async {
    final c = GameController();
    var closed = false;
    await tester.pumpWidget(MaterialApp(
      home: GbScaled(
        child: OptionsPanel(
          ctrl: c,
          onClose: () => closed = true,
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.text('OPÇÕES'), findsOneWidget);

    c.input.down(Btn.right);
    await tester.pump();
    expect(c.textSpeed, textSpeedFast);

    c.input.down(Btn.down);
    c.input.down(Btn.right);
    await tester.pump();
    expect(c.battleAnimations, isFalse);

    c.input.down(Btn.b);
    await tester.pump();
    expect(closed, isTrue);
    c.input.reset();
    expect(tester.takeException(), isNull);
  });

  testWidgets('painel aplica opções de acessibilidade', (tester) async {
    final c = GameController();
    await tester.pumpWidget(MaterialApp(
      home: GbScaled(
        child: OptionsPanel(ctrl: c, onClose: () {}),
      ),
    ));

    for (var i = 0; i < 6; i++) {
      c.input.down(Btn.down);
    }
    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('ACESSO'), findsOneWidget);

    c.input.down(Btn.right);
    await tester.pump();
    expect(c.highContrast, isTrue);

    c.input.down(Btn.down);
    c.input.down(Btn.right);
    await tester.pump();
    expect(c.textSize, textSizeLarge);

    c.input.down(Btn.down);
    c.input.down(Btn.right);
    await tester.pump();
    expect(c.reduceFlashes, isTrue);

    c.input.down(Btn.b);
    await tester.pump();
    expect(find.text('OPÇÕES'), findsOneWidget);
    c.input.reset();
  });

  testWidgets('painel de acessibilidade cabe com fonte grande', (tester) async {
    final c = GameController()..cycleTextSize(1);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(
          textScaler: TextScaler.linear(1.12),
        ),
        child: GbScaled(
          child: OptionsPanel(ctrl: c, onClose: () {}),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);

    for (var i = 0; i < 6; i++) {
      c.input.down(Btn.down);
    }
    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('ACESSO'), findsOneWidget);
    expect(tester.takeException(), isNull);

    c.input.down(Btn.b);
    c.input.down(Btn.up);
    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('TECLAS'), findsOneWidget);
    expect(tester.takeException(), isNull);
    c.input.reset();
  });

  testWidgets('painel captura e aplica uma nova tecla', (tester) async {
    final c = GameController();
    await tester.pumpWidget(MaterialApp(
      home: GbScaled(
        child: OptionsPanel(ctrl: c, onClose: () {}),
      ),
    ));

    for (var i = 0; i < 5; i++) {
      c.input.down(Btn.down);
    }
    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('TECLAS'), findsOneWidget);

    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('PRESSIONE: CIMA'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    await tester.pump();
    expect(c.keyBindings.buttonFor(LogicalKeyboardKey.keyQ), Btn.up);
    expect(find.text('PRESSIONE: CIMA'), findsNothing);

    c.input.reset();
    await tester.pumpWidget(const SizedBox.shrink());
    expect(tester.takeException(), isNull);
  });
}
