import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/ui/dialog_overlay.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/red_font.dart';

const _key = Key('dialog-golden');

class _ToleranceComparator extends LocalFileComparator {
  _ToleranceComparator(super.testFile);

  static const double _tolerance = 0.002;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    if (autoUpdateGoldenFiles) {
      await update(golden, imageBytes);
      return true;
    }
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    final passed = result.passed || result.diffPercent <= _tolerance;
    if (passed) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

Future<void> _loadFonts() async {
  final loader = FontLoader('PixelifySans')
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
    await FxAtlas.load();
    RedFont.reset();
    await RedFont.load();
    await _loadFonts();
  });

  const cases = [
    ('540x780', Size(540, 780)),
    ('393x524', Size(393, 524)),
    ('873x393', Size(873, 393)),
  ];

  for (final (name, size) in cases) {
    for (final (tag, choices) in [
      ('texto', const <String>[]),
      ('sim_nao', const ['SIM', 'NÃO']),
    ]) {
      testWidgets('golden Fase 2: diálogo $tag em $name', (tester) async {
        final previous = goldenFileComparator;
        goldenFileComparator =
            _ToleranceComparator(Uri.parse('test/dialog_goldens_test.dart'));
        addTearDown(() => goldenFileComparator = previous);
        tester.view
          ..devicePixelRatio = 1
          ..physicalSize = size;
        addTearDown(tester.view.reset);
        final ctrl = GameController();
        addTearDown(ctrl.dispose);
        ctrl.state.options['textSpeed'] = 'fast';
        await tester.pumpWidget(
          RepaintBoundary(
            key: _key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              home: ColoredBox(
                color: const Color(0xFF181010),
                child: DialogOverlay(
                  ctrl: ctrl,
                  req: DialogRequest(
                    const ['Texto\nda caixa!'],
                    choices: choices,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 320));
        expect(tester.takeException(), isNull);
        await expectLater(
          find.byKey(_key),
          matchesGoldenFile('goldens/fase2/dialog_${tag}_$name.png'),
        );
      });
    }
  }
}
