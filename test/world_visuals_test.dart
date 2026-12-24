import 'dart:ui' as ui;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world_game.dart';
import 'package:gpmon/ui/fx/atlas.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (!Maps.isLoaded) await Maps.load();
  });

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

  group('linha de visão do treinador', () {
    test('só engaja na mesma coluna/linha, à frente e no alcance', () {
      expect(trainerSeesPlayer(dir: Dir.down, sight: 3, dx: 0, dy: 2), isTrue);
      expect(trainerSeesPlayer(dir: Dir.down, sight: 3, dx: 1, dy: 2), isFalse,
          reason: 'diagonal não conta');
      expect(trainerSeesPlayer(dir: Dir.down, sight: 3, dx: 0, dy: -1), isFalse,
          reason: 'atrás do treinador');
      expect(trainerSeesPlayer(dir: Dir.down, sight: 3, dx: 0, dy: 4), isFalse,
          reason: 'além do alcance');
      expect(trainerSeesPlayer(dir: Dir.left, sight: 3, dx: -3, dy: 0), isTrue);
      expect(trainerSeesPlayer(dir: Dir.right, sight: 3, dx: 0, dy: 1), isFalse,
          reason: 'precisa da mesma linha');
    });
  });

  group('NPC WALK', () {
    test('range define as direções permitidas do passo', () {
      expect(RpgGame.wanderDirs('ANY_DIR'), Dir.values);
      expect(RpgGame.wanderDirs('UP_DOWN'), [Dir.up, Dir.down]);
      expect(RpgGame.wanderDirs('LEFT_RIGHT'), [Dir.left, Dir.right]);
      expect(RpgGame.wanderDirs('UP'), [Dir.up]);
      expect(RpgGame.wanderDirs('NONE'), isEmpty);
      expect(RpgGame.wanderDirs(null), isEmpty);
    });
  });

  group('barranco', () {
    test('salto sobe no meio e zera nas pontas', () {
      expect(ledgeHopOffset(0), 0);
      expect(ledgeHopOffset(1), 0);
      expect(ledgeHopOffset(-0.5), 0);
      expect(ledgeHopOffset(0.5), lessThan(0));
      expect(ledgeHopOffset(0.5), closeTo(-6, 0.001));
      expect(ledgeHopOffset(0.25), greaterThan(ledgeHopOffset(0.5)));
    });

    test('mapa real expõe o barranco na direção do salto', () {
      final route1 = Maps.get('route_1');
      expect(route1.ledgeAt(8, 5), Dir.down);
      expect(route1.ledgeAt(0, 0), isNull);
    });
  });

  group('pedra de FORÇA', () {
    const boulder = NpcDef(
      id: 'pedra',
      x: 4,
      y: 6,
      sprite: 'villager',
      properties: {'originalSprite': 'SPRITE_BOULDER'},
    );
    const npc = NpcDef(id: 'npc', x: 1, y: 1, sprite: 'villager');

    test('reconhece a pedra e usa a arte própria', () {
      expect(isBoulderNpc(boulder), isTrue);
      expect(isBoulderNpc(npc), isFalse);
      expect(npcSprite(boulder), 'boulder');
      expect(npcSprite(npc), 'villager');
    });

    test('destino é um tile na direção e limitado ao mapa', () {
      final map = Maps.get('pallet_town');
      expect(
        boulderDestination(map: map, x: 4, y: 6, dx: 1, dy: 0),
        (x: 5, y: 6),
      );
      expect(
        boulderDestination(map: map, x: 4, y: 6, dx: 0, dy: -1),
        (x: 4, y: 5),
      );
      expect(
        boulderDestination(map: map, x: 0, y: 0, dx: -1, dy: 0),
        isNull,
      );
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
        expect(
            worldCharFrame(
                dirIndex: dir, moving: true, progress: 0.1, altFoot: true),
            dir * 3 + 2,
            reason: 'passo seguinte troca de pé = pose B');
        expect(worldCharFrame(dirIndex: dir, moving: true, progress: 0.75),
            dir * 3,
            reason: 'fim do passo volta à pose parada');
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
