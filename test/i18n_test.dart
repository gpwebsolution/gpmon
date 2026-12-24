import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/options_panel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(Data.load);

  setUp(() {
    Data.language = languagePt;
  });

  test('strings PT e EN têm as mesmas chaves', () async {
    Future<Set<String>> keys(String path) async {
      final raw = await rootBundle.loadString(path);
      final map = (jsonDecode(raw) as Map<String, dynamic>)['strings'] as Map;
      return map.keys.cast<String>().toSet();
    }

    expect(await keys('assets/data/strings_pt.json'),
        await keys('assets/data/strings_en.json'));
  });

  test('strings usam POKéMON em vez do termo antigo criatura', () async {
    Future<List<String>> values(String path) async {
      final raw = await rootBundle.loadString(path);
      final map = (jsonDecode(raw) as Map<String, dynamic>)['strings'] as Map;
      return map.values.cast<String>().toList();
    }

    for (final value in await values('assets/data/strings_pt.json')) {
      final clean = value.replaceAll(RegExp(r'\{[^}]+\}'), '');
      expect(clean.toLowerCase(), isNot(contains('criatura')), reason: value);
    }
    for (final value in await values('assets/data/strings_en.json')) {
      final clean = value.replaceAll(RegExp(r'\{[^}]+\}'), '');
      expect(clean.toLowerCase(), isNot(contains('creature')), reason: value);
    }
  });

  test('Data.string alterna idioma com fallback para PT', () {
    expect(Data.string('new_game'), 'NOVO JOGO');
    Data.language = languageEn;
    expect(Data.string('new_game'), 'NEW GAME');
    expect(Data.string('chave_inexistente', 'fallback'), 'fallback');
    expect(Data.string('team_empty'), 'You have no POKéMON yet.');
  });

  test('Data.format interpola argumentos localizados', () {
    Data.language = languageEn;
    expect(
      Data.format('dex_counts', {'seen': '2', 'caught': '1'}),
      'SEEN 2  CAUGHT 1',
    );
    expect(Data.string('opt_language'), 'LANGUAGE');
  });

  test('controlador alterna e normaliza o idioma', () {
    final c = GameController();
    expect(c.language, languagePt);
    c.cycleLanguage(1);
    expect(c.language, languageEn);
    expect(Data.language, languageEn);
    expect(c.state.options['language'], languageEn);
    c.cycleLanguage(1);
    expect(c.language, languagePt);
    c.state.options['language'] = 'xx';
    expect(c.language, languagePt);
  });

  testWidgets('painel de opções troca PT/EN na linha IDIOMA', (tester) async {
    final c = GameController();
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: GbScaled(
          child: OptionsPanel(
              ctrl: c, mode: OptionsPanelMode.settings, onClose: () {})),
    ));
    expect(find.text('IDIOMA'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      c.input.down(Btn.down);
    }
    c.input.down(Btn.a);
    await tester.pump();
    expect(c.language, languageEn);
    expect(find.text('LANGUAGE'), findsOneWidget);
    expect(find.text('ENGLISH'), findsOneWidget);
    expect(tester.takeException(), isNull);
    c.input.reset();
  });
}
