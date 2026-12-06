import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/audio/audio_manifest.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/move_anims.dart';
import 'package:gpmon/ui/fx/move_fx.dart';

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

  test('contrato: assinaturas únicas e ao menos um átomo além de sfx', () {
    final signatures = <String, String>{};
    for (final anim in MoveAnims.all.values) {
      expect(anim.atoms.any((a) => a.kind != 'sfx'), isTrue,
          reason: '${anim.id}: só tem sfx');
      for (final atom in anim.atoms) {
        if (atom.sprite != null) {
          expect(FxAtlas.maybe(atom.sprite!), isNotNull,
              reason: '${anim.id}: sprite ${atom.sprite} ausente');
        }
        if (atom.sfx != null) {
          expect(manifest.byId(atom.sfx!), isNotNull,
              reason: '${anim.id}: sfx ${atom.sfx} ausente');
        }
      }
      final kinds = anim.atoms.map((a) => a.kind).toSet().toList()..sort();
      final sig = [
        anim.projectile ?? '-',
        anim.impactSprite,
        anim.frames,
        anim.path.name,
        kinds.join(','),
      ].join('|');
      expect(signatures.containsKey(sig), isFalse,
          reason: '${anim.id} repete a assinatura de ${signatures[sig]}: $sig');
      signatures[sig] = anim.id;
    }
  });

  test('contrato: cada golpe do jogo tem animação própria', () {
    for (final move in Data.moves.values) {
      expect(MoveAnims.forId(move.id), isNotNull,
          reason: '${move.id} sem entrada em move_anims.json');
    }
  });

  test('intenção visual distinta por golpe', () {
    MoveAnim a(String id) => MoveAnims.forId(id)!;

    expect(a('investida').path, MoveFxPath.linear);
    expect(a('impulso').path, MoveFxPath.linear);
    expect(a('rabada').projectile, 'speed_line');
    expect(a('mordida').atoms.any((x) => x.kind == 'darken'), isTrue);
    expect(a('furia').atoms.where((x) => x.kind == 'shake').length,
        greaterThanOrEqualTo(3));
    expect(a('encolher').impactSprite, 'arrow_up_s');
    expect(a('agilidade').projectile, 'speed_line');
    expect(a('agilidade').ring, isTrue);
    expect(a('grito').ring, isTrue);
    expect(a('medo').ring, isTrue);
    expect(a('sonifero').status, isTrue);
    expect(a('sonifero').projectile, 'zzz_small');
    expect(a('estatica').status, isTrue);
    expect(a('brasa').projectile, 'flame');
    expect(a('brasa').impactSprite, 'explosion');
    expect(a('jato').projectile, 'drop');
    expect(a('hidro').projectile, 'drop');
    expect(a('vinha').spin, isTrue);
    expect(a('folha').spin, isTrue);
    expect(a('absorver').projectile, 'heal_shine');
    expect(a('congelar').atoms.any((x) => x.kind == 'invert'), isTrue);
    expect(a('lanca').atoms.any((x) => x.kind == 'darken'), isTrue);
    expect(a('struggle').frames, isNot(a('investida').frames));
  });
}
