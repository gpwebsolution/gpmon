import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/game/world_game.dart';

final List<String> _mapIds =
    (jsonDecode(File('assets/maps/index.json').readAsStringSync()) as List)
        .cast<String>();

/// Desenha o mundo como o `GameWidget` faria: janela lógica 160x144 escalada
/// por fator inteiro e centralizada sobre o bezel (modo PADRÃO).
class _WorldPainter extends CustomPainter {
  final RpgGame game;

  const _WorldPainter(this.game);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF071120),
    );
    final scale =
        min(size.width / screenLogicalWidth, size.height / screenLogicalHeight)
            .floor()
            .clamp(1, 1000)
            .toDouble();
    final gameW = screenLogicalWidth * scale;
    final gameH = screenLogicalHeight * scale;
    final left = (size.width - gameW) / 2;
    final top = (size.height - gameH) / 2;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(left, top, gameW, gameH));
    canvas.translate(left + gameW / 2, top + gameH / 2);
    canvas.scale(scale);
    final cam = game.camera.viewfinder.position;
    canvas.translate(-cam.x, -cam.y);
    game.renderWorld(canvas);
    canvas.restore();

    canvas.drawRect(
      Rect.fromLTWH(left, top, gameW, gameH).deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFF274A6D),
    );
  }

  @override
  bool shouldRepaint(covariant _WorldPainter oldDelegate) => false;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    Directory('test/goldens/maps').createSync(recursive: true);
  });

  for (final id in _mapIds) {
    testWidgets(
      'golden do mapa $id em 393x524',
      (tester) async {
        final ctrl = GameController();
        addTearDown(ctrl.dispose);
        final map = Maps.get(id);
        ctrl.state
          ..mapId = id
          ..x = map.width ~/ 2
          ..y = map.height ~/ 2
          ..flags.add('intro');

        final game = RpgGame(ctrl);
        ctrl.game = game;
        game.overlays.addEntry('hint', (_, __) => const SizedBox.shrink());
        game.onGameResize(Vector2(393, 524));
        await tester.runAsync(game.onLoad);
        await tester.pump();

        tester.view
          ..physicalSize = const Size(393, 524)
          ..devicePixelRatio = 1;
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: RepaintBoundary(
                key: const Key('map-golden'),
                child: SizedBox(
                  width: 393,
                  height: 524,
                  child: CustomPaint(painter: _WorldPainter(game)),
                ),
              ),
            ),
          ),
        );
        await expectLater(
          find.byKey(const Key('map-golden')),
          matchesGoldenFile('goldens/maps/$id.png'),
        );
        tester.view.reset();
      },
      skip: !Platform.isLinux,
    );
  }
}
