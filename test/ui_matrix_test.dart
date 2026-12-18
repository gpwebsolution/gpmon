import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/ui/dex_overlay.dart';
import 'package:gpmon/ui/dialog_overlay.dart';
import 'package:gpmon/ui/ending_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/gb.dart';
import 'package:gpmon/ui/options_panel.dart';
import 'package:gpmon/ui/pause_overlay.dart';
import 'package:gpmon/ui/pc_overlay.dart';
import 'package:gpmon/ui/shop_overlay.dart';
import 'package:gpmon/ui/title_screen.dart';
import 'package:gpmon/ui/tutorial_hint.dart';

const _sizes = [
  Size(540, 780),
  Size(393, 524),
  Size(873, 393),
];
const _scales = [1.0, 1.5];
const _languages = [languagePt, languageEn];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await FxAtlas.load();
    final loader = FontLoader('PixelifySans')
      ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
    await loader.load();
  });

  tearDown(() => Data.language = languagePt);

  Future<GameController> pumpScreen(
    WidgetTester tester,
    Size size,
    double scale,
    String lang,
    Widget Function(GameController ctrl) build,
  ) async {
    Data.language = lang;
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final ctrl = GameController();
    ctrl.state.options['language'] = lang;
    addTearDown(ctrl.dispose);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
          size: size,
          devicePixelRatio: 1,
          textScaler: TextScaler.linear(scale),
        ),
        child: SizedBox(
          width: size.width,
          height: size.height,
          child: build(ctrl),
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 20));
    expect(tester.takeException(), isNull,
        reason: '$size scale=$scale lang=$lang');
    expect(find.byType(ErrorWidget), findsNothing);
    return ctrl;
  }

  testWidgets('matriz: título e novo jogo', (tester) async {
    for (final size in _sizes) {
      for (final scale in _scales) {
        for (final lang in _languages) {
          final ctrl = await pumpScreen(tester, size, scale, lang, (c) {
            c.hasSave = true;
            return TitleScreen(ctrl: c);
          });
          ctrl.input.down(Btn.a);
          await tester.pump(const Duration(milliseconds: 20));
          expect(tester.takeException(), isNull,
              reason: 'novo jogo $size scale=$scale lang=$lang');
        }
      }
    }
  });

  testWidgets('matriz: pausa, time e mochila', (tester) async {
    for (final size in _sizes) {
      for (final scale in _scales) {
        for (final lang in _languages) {
          var ctrl = await pumpScreen(
              tester, size, scale, lang, (c) => PauseOverlay(ctrl: c));
          ctrl.input.down(Btn.a);
          await tester.pump(const Duration(milliseconds: 20));
          expect(tester.takeException(), isNull,
              reason: 'time $size scale=$scale lang=$lang');

          ctrl = await pumpScreen(
              tester, size, scale, lang, (c) => PauseOverlay(ctrl: c));
          ctrl.input.down(Btn.down);
          ctrl.input.down(Btn.a);
          await tester.pump(const Duration(milliseconds: 20));
          expect(tester.takeException(), isNull,
              reason: 'mochila $size scale=$scale lang=$lang');
        }
      }
    }
  });

  testWidgets('matriz: opções', (tester) async {
    for (final size in _sizes) {
      for (final scale in _scales) {
        for (final lang in _languages) {
          await pumpScreen(
            tester,
            size,
            scale,
            lang,
            (c) => GbScaled(child: OptionsPanel(ctrl: c, onClose: () {})),
          );
        }
      }
    }
  });

  testWidgets('matriz: GPDex', (tester) async {
    for (final size in _sizes) {
      for (final scale in _scales) {
        for (final lang in _languages) {
          await pumpScreen(tester, size, scale, lang, (c) {
            final ids = Data.species.keys.take(4).toList();
            c.state.dexSeen.addAll(ids);
            c.state.dexCaught.add(ids.first);
            return DexOverlay(ctrl: c);
          });
        }
      }
    }
  });

  testWidgets('matriz: loja', (tester) async {
    for (final size in _sizes) {
      for (final scale in _scales) {
        for (final lang in _languages) {
          await pumpScreen(
            tester,
            size,
            scale,
            lang,
            (c) =>
                ShopOverlay(ctrl: c, shop: Data.shops['viridian_mart_clerk']!),
          );
        }
      }
    }
  });

  testWidgets('matriz: PC', (tester) async {
    for (final size in _sizes) {
      for (final scale in _scales) {
        for (final lang in _languages) {
          await pumpScreen(
              tester, size, scale, lang, (c) => PcOverlay(ctrl: c));
        }
      }
    }
  });

  testWidgets('matriz: diálogo e escolha', (tester) async {
    for (final size in _sizes) {
      for (final scale in _scales) {
        for (final lang in _languages) {
          await pumpScreen(
            tester,
            size,
            scale,
            lang,
            (c) => DialogOverlay(
              ctrl: c,
              req: DialogRequest(
                const [
                  'Um texto bem comprido para testar a quebra de linha em '
                      'todas as larguras e escalas de fonte do aparelho.'
                ],
                choices: const ['SIM', 'NÃO'],
              ),
            ),
          );
        }
      }
    }
  });

  testWidgets('matriz: tutorial', (tester) async {
    for (final size in _sizes) {
      for (final scale in _scales) {
        for (final lang in _languages) {
          await pumpScreen(tester, size, scale, lang, (c) {
            c.hint = 'Dica longa para conferir quebra de linha e margens '
                'seguras em telas pequenas e grandes.';
            return TutorialHintOverlay(ctrl: c);
          });
        }
      }
    }
  });

  testWidgets('matriz: ending', (tester) async {
    for (final size in _sizes) {
      for (final scale in _scales) {
        for (final lang in _languages) {
          await pumpScreen(
              tester, size, scale, lang, (c) => EndingOverlay(ctrl: c));
        }
      }
    }
  });
}
