import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/move_fx.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
  });

  test('templates de golpe usam sprites coerentes', () {
    expect(moveFxFor('contact', ElementType.normal).projectile, isNull);
    expect(moveFxFor('fire', ElementType.fire).projectile, 'flame');
    expect(moveFxFor('fire', ElementType.fire).impactSprite, 'explosion');
    expect(moveFxFor('water', ElementType.water).projectile, 'drop');
    expect(moveFxFor('grass', ElementType.grass).projectile, 'leaf');
    expect(moveFxFor('poison', ElementType.poison).projectile, 'poison_bubble');
    expect(moveFxFor('ice', ElementType.ice).projectile, 'ice');
    expect(moveFxFor('status', ElementType.psychic).ring, isTrue);
    expect(
      moveFxFor('grass', ElementType.grass, drain: true).impactSprite,
      'heal_shine',
    );
  });

  test('tipos futuros caem em animações de reserva', () {
    expect(moveFxFor('novo', ElementType.electric).projectile, 'bolt_a');
    expect(moveFxFor('novo', ElementType.ground).projectile, 'pebble');
    expect(moveFxFor('novo', ElementType.psychic).ring, isTrue);
    expect(moveFxFor('novo', ElementType.normal).impactSprite, 'star_mid');
  });

  test('evento de golpe carrega anim, self e drain', () {
    final drain = BattleEvent.useMove(Side.player, Data.moves['absorver']!);
    expect(drain.anim, 'grass');
    expect(drain.drain, isTrue);
    expect(drain.self, isFalse);
    final self = BattleEvent.useMove(Side.player, Data.moves['agilidade']!);
    expect(self.anim, 'status');
    expect(self.self, isTrue);
  });

  testWidgets('MoveFxPainter desenha todos os templates sem exceção',
      (tester) async {
    const cases = [
      ('contact', ElementType.normal),
      ('fire', ElementType.fire),
      ('water', ElementType.water),
      ('grass', ElementType.grass),
      ('poison', ElementType.poison),
      ('ice', ElementType.ice),
      ('status', ElementType.psychic),
    ];
    for (final (anim, type) in cases) {
      final spec = moveFxFor(anim, type, power: 60);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 160,
              height: 144,
              child: CustomPaint(
                painter: MoveFxPainter(
                  spec: spec,
                  t: 0.7,
                  from: const Offset(38, 64),
                  to: const Offset(124, 34),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull, reason: anim);
    }
  });
}
