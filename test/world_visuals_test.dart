import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/world_game.dart';
import 'package:gpmon/ui/fx/atlas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('porta', () {
    test('fechada e estável sem ninguém atravessando o warp', () {
      for (final progress in [0.0, 0.25, 0.5, 0.75, 0.99]) {
        expect(doorFrame(entering: false, progress: progress), 0,
            reason: 'porta deve ficar no frame 0 fora do warp');
      }
    });

    test('abre em estágios durante o avanço do jogador para o warp', () {
      expect(doorFrame(entering: true, progress: 0.0), 0);
      expect(doorFrame(entering: true, progress: 0.5), 1);
      expect(doorFrame(entering: true, progress: 1.0), 2);
    });
  });

  group('personagem', () {
    test('frame de passo depende da posição no tile, não do relógio', () {
      for (var dir = 0; dir < 4; dir++) {
        expect(worldCharFrame(dirIndex: dir, moving: false, progress: 0.9),
            dir * 3,
            reason: 'parado usa o idle da direção $dir');
        final a = worldCharFrame(dirIndex: dir, moving: true, progress: 0.1);
        final b = worldCharFrame(dirIndex: dir, moving: true, progress: 0.1);
        expect(a, b, reason: 'mesma posição => mesmo frame');
        expect(a, dir * 3 + 1, reason: 'início do passo = pose A');
        expect(worldCharFrame(dirIndex: dir, moving: true, progress: 0.75),
            dir * 3 + 2,
            reason: 'fim do passo = pose B');
      }
    });

    test('left/right mantêm o olho do mesmo lado em todos os frames', () async {
      await FxAtlas.load();
      final s = FxAtlas.sprite('world_player');
      final data = await rootBundle.load(FxAtlas.images[s.image]!);
      final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      final image = (await codec.getNextFrame()).image;
      final raw = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      final bytes = raw!.buffer.asUint8List();

      int colorAt(double x, double y) {
        final i = (y.toInt() * image.width + x.toInt()) * 4;
        return (bytes[i] << 24) |
            (bytes[i + 1] << 16) |
            (bytes[i + 2] << 8) |
            bytes[i + 3];
      }

      const eye = 0x151515ff;
      const eyeXByDir = {2: 5, 3: 10}; // left e right (Dir: down,up,left,right)
      eyeXByDir.forEach((dir, eyeX) {
        final base = dir * 3;
        for (var f = 0; f < 3; f++) {
          final rect = s.frameRect(base + f);
          final y = rect.top + (f == 0 ? 5 : 6); // pose>0 tem bob de 1 px
          final x = rect.left + eyeX;
          expect(colorAt(x, y), eye,
              reason: 'direção $dir frame $f perdeu o olho do lado correto');
        }
      });
      image.dispose();
    });
  });
}
