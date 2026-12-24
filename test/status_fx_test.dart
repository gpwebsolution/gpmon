import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data/models.dart';
import 'package:gpmon/ui/battle/status_fx.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/move_fx.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await FxAtlas.load();
  });

  test('cada status tem perfil próprio com sprite do atlas', () {
    final sprites = <String>{};
    final motions = <StatusMotion>{};
    for (final status in Status.values) {
      final profile = statusFxFor(status);
      expect(profile.sprite, isNotEmpty, reason: '$status');
      expect(profile.count, greaterThan(0), reason: '$status');
      expect(FxAtlas.maybe(profile.sprite), isNotNull,
          reason: '$status: ${profile.sprite}');
      sprites.add(profile.sprite);
      motions.add(profile.motion);
    }
    expect(sprites.length, greaterThanOrEqualTo(6));
    expect(motions.length, greaterThanOrEqualTo(4));
  });

  test('status usa partículas coerentes com a condição', () {
    expect(statusFxFor(Status.poison).sprite, 'poison_bubble');
    expect(statusFxFor(Status.toxic).sprite, 'poison_bubble');
    expect(statusFxFor(Status.toxic).count,
        greaterThan(statusFxFor(Status.poison).count));
    expect(statusFxFor(Status.burn).sprite, 'flame');
    expect(statusFxFor(Status.paralysis).sprite, 'bolt_b');
    expect(statusFxFor(Status.sleep).sprite, 'zzz_small');
    expect(statusFxFor(Status.freeze).sprite, 'ice');
    expect(statusFxFor(Status.burn).motion, StatusMotion.ember);
    expect(statusFxFor(Status.freeze).motion, StatusMotion.fall);
  });

  testWidgets('StatusFxPainter desenha todos os status sem exceção',
      (tester) async {
    for (final status in Status.values) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 160,
              height: 144,
              child: CustomPaint(
                painter: StatusFxPainter(
                  profile: statusFxFor(status),
                  t: 0.5,
                  center: const Offset(80, 50),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: '$status');
    }
  });

  testWidgets('recall e spawn desenham sem exceção', (tester) async {
    final painters = <CustomPainter>[
      RecallFxPainter(t: 0.5, center: Offset(80, 50)),
      SpawnFxPainter(t: 0.5, center: Offset(80, 50)),
      StatFxPainter(
          up: true, t: 0.5, center: Offset(80, 50), color: Colors.cyan),
      StatFxPainter(
          up: false, t: 0.5, center: Offset(80, 50), color: Colors.red),
    ];
    for (final painter in painters) {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 160,
              height: 144,
              child: CustomPaint(painter: painter),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });
}
