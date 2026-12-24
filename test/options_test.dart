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

  test('paleta alterna entre SUPER GAME BOY e GAME BOY', () {
    expect(normalizeColorMode(null), colorModeSgb);
    expect(normalizeColorMode('gbc'), colorModeSgb);
    expect(normalizeColorMode('gb'), colorModeGb);
    expect(nextColorMode('gb', 1), colorModeSgb);
    expect(nextColorMode('gb', -1), colorModeSgb);
    expect(nextColorMode(colorModeSgb, 1), colorModeGb);
    expect(colorModeLabel('gb'), 'GAME BOY');
    expect(colorModeLabel(null), 'SUPER GAME BOY');
  });

  test('estilo de batalha alterna entre MUDANÇA e FIXO', () {
    expect(normalizeBattleStyle(null), battleStyleShift);
    expect(battleStyleLabel(battleStyleShift), 'MUDANÇA');
    expect(battleStyleLabel(battleStyleSet), 'FIXO');
    expect(nextBattleStyle(battleStyleShift, 1), battleStyleSet);
    expect(nextBattleStyle(battleStyleSet, 1), battleStyleShift);
  });

  test('tela alterna entre PADRÃO (160x144) e AMPLA', () {
    expect(normalizeScreenMode(null), screenModeDefault);
    expect(nextScreenMode('default', 1), screenModeWide);
    expect(screenModeLabel('wide'), 'AMPLA');
  });

  test('volume usa oito passos', () {
    expect(nextVolumeStep(0, -1), 0);
    expect(nextVolumeStep(8, 1), 8);
    expect(volumeStepValue(4), 0.5);
  });

  test('atraso do texto acompanha a velocidade', () {
    expect(FxTimings.textTypeDelay('fast'), const Duration(milliseconds: 17));
    expect(FxTimings.textTypeDelay('medium'), const Duration(milliseconds: 50));
    expect(FxTimings.textTypeDelay('slow'), const Duration(milliseconds: 83));
  });

  test('opções padrão e normalização descartam tipos inválidos', () {
    final defaults = defaultGameOptions();
    expect(defaults['colorMode'], colorModeSgb);
    expect(defaults['battleStyle'], battleStyleShift);
    expect(defaults['language'], languagePt);
    expect(defaults.containsKey('shinyEnabled'), isFalse);

    final normalized = normalizeOptions({
      'textSpeed': 42,
      'colorMode': 'gbc',
      'battleStyle': 99,
      'screenMode': 'zoom',
      'language': 99,
      'volumeSfx': 2.5,
      'dayNight': true,
    });
    expect(normalized['textSpeed'], textSpeedMedium);
    expect(normalized['colorMode'], colorModeSgb);
    expect(normalized['battleStyle'], battleStyleShift);
    expect(normalized['screenMode'], screenModeDefault);
    expect(normalized['language'], languagePt);
    expect(normalized['volumeSfx'], 1.0);
    expect(normalized.containsKey('dayNight'), isFalse);
    expect(normalized.containsKey('weather'), isFalse);
  });

  test('controlador aplica opções no estado', () {
    final c = GameController();
    expect(c.textSpeed, textSpeedMedium);
    c.cycleTextSpeed(1);
    expect(c.textSpeed, textSpeedFast);
    c.toggleBattleAnimations();
    expect(c.battleAnimations, isFalse);
    c.cycleBattleStyle(1);
    expect(c.battleStyle, battleStyleSet);
    c.cycleColorMode();
    expect(c.colorMode, colorModeGb);
    c.toggleHighContrast();
    expect(c.highContrast, isTrue);
    c.toggleReduceFlashes();
    expect(c.reduceFlashes, isTrue);
    c.cycleTextSize(1);
    expect(c.textScale, 1.12);
  });

  testWidgets('OPTION do jogo reúne as três opções Red e todos os ajustes',
      (tester) async {
    final c = GameController();
    var closed = false;
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GbScaled(
        child: OptionsPanel(ctrl: c, onClose: () => closed = true),
      ),
    ));
    expect(tester.takeException(), isNull);
    expect(find.text('OPTION'), findsOneWidget);
    expect(find.text('VELOCIDADE'), findsOneWidget);
    expect(find.text('ANIMAÇÃO'), findsOneWidget);
    expect(find.text('ESTILO'), findsOneWidget);
    expect(find.text('PALETA'), findsOneWidget);
    expect(find.text('IDIOMA'), findsOneWidget);
    expect(find.text('VOLUME'), findsOneWidget);
    expect(find.text('MÚSICA'), findsOneWidget);
    expect(find.text('EFEITOS'), findsOneWidget);
    expect(find.text('TECLAS'), findsOneWidget);
    expect(find.text('ACESSO'), findsOneWidget);
    expect(find.text('VOLTAR'), findsOneWidget);
    expect(find.text('BRILHANTES'), findsNothing);

    c.input.down(Btn.right);
    await tester.pump();
    expect(c.textSpeed, textSpeedFast);
    c.input.down(Btn.down);
    c.input.down(Btn.right);
    await tester.pump();
    expect(c.battleAnimations, isFalse);
    c.input.down(Btn.down);
    c.input.down(Btn.right);
    await tester.pump();
    expect(c.battleStyle, battleStyleSet);
    c.input.down(Btn.down);
    c.input.down(Btn.right);
    await tester.pump();
    expect(c.colorMode, colorModeGb);

    c.input.down(Btn.b);
    await tester.pump();
    expect(closed, isTrue);
    c.input.reset();
  });

  testWidgets('AJUSTES reúne volume, tela, controles, idioma e paleta',
      (tester) async {
    final c = GameController();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GbScaled(
        child: OptionsPanel(
          ctrl: c,
          mode: OptionsPanelMode.settings,
          onClose: () {},
        ),
      ),
    ));
    expect(find.text('AJUSTES'), findsOneWidget);
    expect(find.text('PALETA'), findsOneWidget);
    expect(find.text('IDIOMA'), findsOneWidget);
    expect(find.text('VOLUME'), findsOneWidget);
    expect(find.text('MÚSICA'), findsOneWidget);
    expect(find.text('EFEITOS'), findsOneWidget);
    expect(find.text('CONTROLES'), findsOneWidget);
    expect(find.text('D-PAD'), findsOneWidget);
    expect(find.text('TELA'), findsOneWidget);
    expect(find.text('TECLAS'), findsOneWidget);
    expect(find.text('ACESSO'), findsOneWidget);
    expect(find.text('SUPER GB'), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      c.input.down(Btn.down);
    }
    c.input.down(Btn.right);
    await tester.pump();
    expect(c.colorMode, colorModeGb);
    expect(find.text('GAME BOY'), findsOneWidget);
    c.input.reset();
  });

  testWidgets('lista de opções rola e mantém o cursor visível', (tester) async {
    final c = GameController();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GbScaled(
        child: OptionsPanel(
          ctrl: c,
          mode: OptionsPanelMode.settings,
          onClose: () {},
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
    final scale = tester.getSize(find.byType(GbScaled)).height / 144;
    final scrollable = tester.state<ScrollableState>(find.byType(Scrollable));
    final viewport = tester.getRect(find.byKey(const Key('optionsScroll')));
    final first = tester.getRect(find.byKey(const ValueKey('optionsRow0')));
    expect(first.height, closeTo(8 * scale, 0.001));
    expect(scrollable.position.maxScrollExtent, greaterThan(0));

    for (var i = 0; i < 14; i++) {
      c.input.down(Btn.down);
    }
    await tester.pump();
    expect(scrollable.position.pixels, greaterThan(0));
    final last = tester.getRect(find.byKey(const ValueKey('optionsRow14')));
    expect(last.top, greaterThanOrEqualTo(viewport.top - 0.01));
    expect(last.bottom, lessThanOrEqualTo(viewport.bottom + 0.01));

    c.input.down(Btn.down);
    await tester.pump();
    expect(scrollable.position.pixels, 0);
    final back = tester.getRect(find.byKey(const ValueKey('optionsRow0')));
    expect(back.top, greaterThanOrEqualTo(viewport.top - 0.01));
    expect(back.bottom, lessThanOrEqualTo(viewport.bottom + 0.01));

    await tester.drag(
      find.byKey(const Key('optionsScroll')),
      const Offset(0, -40),
    );
    await tester.pump();
    expect(scrollable.position.pixels, greaterThan(0));
    c.input.reset();
  });

  testWidgets('linhas de opções não se sobrepõem', (tester) async {
    final c = GameController();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GbScaled(
        child: OptionsPanel(
          ctrl: c,
          mode: OptionsPanelMode.settings,
          onClose: () {},
        ),
      ),
    ));
    final scale = tester.getSize(find.byType(GbScaled)).height / 144;
    Rect? previous;
    for (var i = 0; i < 15; i++) {
      final row = tester.getRect(find.byKey(ValueKey('optionsRow$i')));
      expect(row.height, closeTo(8 * scale, 0.001));
      if (previous != null) {
        expect(row.top, greaterThanOrEqualTo(previous.bottom - 0.01));
      }
      previous = row;
    }
    c.input.reset();
  });

  testWidgets('AJUSTES abre ACESSO e TECLAS', (tester) async {
    final c = GameController();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GbScaled(
        child: OptionsPanel(
          ctrl: c,
          mode: OptionsPanelMode.settings,
          onClose: () {},
        ),
      ),
    ));

    for (var i = 0; i < 13; i++) {
      c.input.down(Btn.down);
    }
    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('ACESSO'), findsOneWidget);
    c.input.down(Btn.right);
    await tester.pump();
    expect(c.highContrast, isTrue);
    c.input.down(Btn.b);
    await tester.pump();
    expect(find.text('AJUSTES'), findsOneWidget);

    c.input.down(Btn.up);
    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('TECLAS'), findsOneWidget);
    c.input.down(Btn.a);
    await tester.pump();
    expect(find.text('PRESSIONE: CIMA'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyQ);
    await tester.pump();
    expect(c.keyBindings.buttonFor(LogicalKeyboardKey.keyQ), Btn.up);
    c.input.reset();
  });
}
