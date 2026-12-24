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

  test('sprites Gen 1 têm 56x56 na frente e 32x32 nas costas', () async {
    expect(Data.species.length, 151);
    for (final sp in Data.species.values) {
      for (final (asset, size) in [
        (sp.frontAsset, 56),
        (sp.backAsset, 32),
      ]) {
        final bytes = await rootBundle.load(asset);
        final codec = await ui.instantiateImageCodec(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
        final frame = await codec.getNextFrame();
        final image = frame.image;
        expect(image.width, size, reason: asset);
        expect(image.height, size, reason: asset);
        image.dispose();
        codec.dispose();
      }
    }
  });

  testWidgets('CreatureSprite desenha sombra e roda idle sem exceções',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(
            child: CreatureSprite(
              asset: 'assets/images/pokemon/front/001.png',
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
