import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/move_anims.dart';

void main() {
  late AudioManifest manifest;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await FxAtlas.load();
    manifest = await AudioManifest.load();
    await MoveAnims.load(knownSfx: manifest.entries.keys.toSet());
  });

  test('move_anims.json carrega todos os golpes com átomos válidos', () {
    expect(MoveAnims.isLoaded, isTrue);
    expect(MoveAnims.all.length, greaterThanOrEqualTo(21));
    for (final anim in MoveAnims.all.values) {
      expect(anim.frames, greaterThan(0));
      expect(anim.impactAt, inInclusiveRange(0.0, 1.0));
      for (final atom in anim.atoms) {
        expect(atom.frame, inInclusiveRange(0, anim.frames));
        if (atom.sfx != null) {
          expect(manifest.byId(atom.sfx!), isNotNull,
              reason: '${anim.id}: sfx ${atom.sfx} ausente');
        }
      }
    }
  });

  test('golpes conhecidos usam sprite de impacto do atlas', () {
    for (final anim in MoveAnims.all.values) {
      expect(FxAtlas.maybe(anim.impactSprite), isNotNull,
          reason: '${anim.id}: ${anim.impactSprite}');
      if (anim.projectile != null) {
        expect(FxAtlas.maybe(anim.projectile!), isNotNull,
            reason: '${anim.id}: ${anim.projectile}');
      }
    }
  });

  test('MoveAnim.specFor aplica cor do tipo e impacto', () {
    final anim = MoveAnims.forMove(Data.moves['brasa']!);
    expect(anim.id, 'brasa');
    final spec = anim.specFor(ElementType.fire);
    expect(spec.frames, anim.frames);
    expect(spec.impactAt, anim.impactAt);
    expect(spec.color, ElementType.fire.color);
    expect(anim.impactFrame, (anim.frames * anim.impactAt).round());
  });

  test('golpe fora do JSON cai em animação de reserva', () {
    final move = Move(
      id: 'teste_reserva',
      name: 'Teste',
      type: ElementType.normal,
      category: MoveCategory.physical,
      power: 40,
      accuracy: 100,
      pp: 10,
      anim: 'contact',
    );
    final anim = MoveAnims.forMove(move);
    expect(anim.id, 'teste_reserva');
    expect(anim.frames, greaterThan(0));
    expect(anim.atoms.any((a) => a.kind == 'shake'), isTrue);
  });
}
