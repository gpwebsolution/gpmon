import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/ui/fx/creature_sprite.dart';
import 'package:gpmon/ui/fx/timings.dart';
import 'package:gpmon/ui/gb.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('idle alterna dois frames pelo FrameClock', () {
    expect(creatureIdlePhase(0), 0);
    expect(creatureIdlePhase(FxTimings.idleStep - 1), 0);
    expect(creatureIdlePhase(FxTimings.idleStep), 1);
    expect(creatureIdlePhase(FxTimings.idleStep * 2 - 1), 1);
    expect(creatureIdlePhase(FxTimings.idleStep * 2), 0);
  });

  test('todos os sprites têm 32x32 e contorno padronizado', () async {
    expect(Data.species.length, 100);
    for (final sp in Data.species.values) {
      for (final asset in [sp.frontAsset, sp.backAsset]) {
        final bytes = await rootBundle.load(asset);
        final codec = await ui.instantiateImageCodec(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
        final frame = await codec.getNextFrame();
        final image = frame.image;
        expect(image.width, 32, reason: asset);
        expect(image.height, 32, reason: asset);
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        expect(data, isNotNull, reason: asset);
        final pixels = data!.buffer.asUint8List();
        var outlined = false;
        for (var i = 0; i + 3 < pixels.length; i += 4) {
          if (pixels[i] == 0x1b &&
              pixels[i + 1] == 0x24 &&
              pixels[i + 2] == 0x1a &&
              pixels[i + 3] == 0xff) {
            outlined = true;
            break;
          }
        }
        expect(outlined, isTrue, reason: 'contorno ausente em $asset');
        image.dispose();
        codec.dispose();
      }
    }
  });

  testWidgets('CreatureSprite desenha sombra e roda idle sem exceções',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: CreatureSprite(
              asset: 'assets/images/creatures/brasito_front.png',
              size: 64,
            ),
          ),
        ),
      ),
    );
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);
    expect(find.byType(PixelImage), findsOneWidget);
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
