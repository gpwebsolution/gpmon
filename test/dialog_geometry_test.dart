import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/ui/dialog_overlay.dart';
import 'package:gpmon/ui/fx/red_font.dart';

const _sizes = [
  Size(540, 780),
  Size(393, 524),
  Size(873, 393),
];

Future<void> _loadFonts() async {
  RedFont.reset();
  await RedFont.load();
  final loader = FontLoader('PixelifySans')
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/PixelifySans-Bold.ttf'));
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(_loadFonts);

  test('RED_UI_SPEC.json bate com a geometria do Red', () {
    final spec = jsonDecode(File('docs/RED_UI_SPEC.json').readAsStringSync())
        as Map<String, dynamic>;
    final screen = spec['screen'] as Map<String, dynamic>;
    expect(screen['width_px'], 160);
    expect(screen['height_px'], 144);
    expect(screen['tile_px'], 8);

    final dialog = spec['dialog_box'] as Map<String, dynamic>;
    expect(dialog['origin_tile'], [0, 12]);
    expect(dialog['size_tiles'], [20, 6]);
    expect(dialog['size_px'], [160, 48]);
    expect(dialog['text_origin_tile'], [1, 14]);
    expect(dialog['text_second_line_tile'], [1, 16]);
    expect((dialog['continuation_arrow'] as Map)['tile'], [18, 16]);

    final text = spec['text'] as Map<String, dynamic>;
    expect(text['columns'], 18);
    expect(text['lines_per_page'], 2);
    expect(text['speed_frames_per_char'], {'fast': 1, 'medium': 3, 'slow': 5});

    final menu = spec['two_option_menu'] as Map<String, dynamic>;
    expect(menu['origin_tile'], [14, 7]);
    expect(menu['size_tiles'], [6, 5]);
    expect(menu['origin_px'], [112, 56]);
    expect(menu['size_px'], [48, 40]);
  });

  for (final size in _sizes) {
    testWidgets('caixa de diálogo 160x48 na geometria do Red em $size',
        (tester) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      ctrl.state.options['textSpeed'] = 'fast';
      await tester.pumpWidget(MaterialApp(
        debugShowCheckedModeBanner: false,
        home: DialogOverlay(
          ctrl: ctrl,
          req: DialogRequest(const ['Olá\nMundo!']),
        ),
      ));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);

      final scale = math.min(size.width / 160, size.height / 144);
      final offX = (size.width - 160 * scale) / 2;
      final offY = (size.height - 144 * scale) / 2;
      double x(double logical) => offX + logical * scale;
      double y(double logical) => offY + logical * scale;

      final box = tester.getRect(find.byKey(const Key('dialog-box')));
      expect(box.left, closeTo(x(0), 0.01));
      expect(box.top, closeTo(y(96), 0.01));
      expect(box.width, closeTo(160 * scale, 0.01));
      expect(box.height, closeTo(48 * scale, 0.01));

      final line1 = tester.getRect(find.byKey(const Key('dialog-line-1')));
      expect(line1.left, closeTo(x(8), 0.01));
      expect(line1.top, closeTo(y(112), 0.01));
      expect(line1.width, closeTo(144 * scale, 0.01));
      expect(line1.height, closeTo(8 * scale, 0.01));

      final line2 = tester.getRect(find.byKey(const Key('dialog-line-2')));
      expect(line2.left, closeTo(x(8), 0.01));
      expect(line2.top, closeTo(y(128), 0.01));

      final arrow = tester.getRect(find.byKey(const Key('dialog-arrow')));
      expect(arrow.left, closeTo(x(144), 0.01));
      expect(arrow.top, closeTo(y(128), 0.01));
      expect(arrow.width, closeTo(8 * scale, 0.01));
      expect(arrow.height, closeTo(8 * scale, 0.01));
    });
  }

  testWidgets('menu SIM/NÃO em 6x5 tiles em (14,7)', (tester) async {
    const size = Size(160, 144);
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size;
    addTearDown(tester.view.reset);
    final ctrl = GameController();
    addTearDown(ctrl.dispose);
    ctrl.state.options['textSpeed'] = 'fast';
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: DialogOverlay(
        ctrl: ctrl,
        req: DialogRequest(
          const ['Escolher?'],
          choices: const ['SIM', 'NÃO'],
        ),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 250));
    expect(tester.takeException(), isNull);
    final box = tester.getRect(find.byKey(const Key('choice-box')));
    expect(box.left, closeTo(112, 0.01));
    expect(box.top, closeTo(56, 0.01));
    expect(box.width, closeTo(48, 0.01));
    expect(box.height, closeTo(40, 0.01));
    expect(find.byWidgetPredicate((w) => w is RedText && w.text == 'SIM'),
        findsOneWidget);
    expect(find.byWidgetPredicate((w) => w is RedText && w.text == 'NÃO'),
        findsOneWidget);
  });
}
