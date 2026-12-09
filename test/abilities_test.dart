import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/battle.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/ruleset.dart';

/// Acerta sempre, não critica, usa dano máximo e controla efeitos de contato.
class _SeqRandom implements Random {
  _SeqRandom({this.contact = false});
  final bool contact;
  var _sixteenth = 0;

  @override
  bool nextBool() => false;

  @override
  double nextDouble() => 0.5;

  @override
  int nextInt(int max) {
    if (max == 256) return 0;
    if (max == 16) {
      _sixteenth++;
      if (_sixteenth == 1) return 15;
      return 15;
    }
    if (max == 4) return 3;
    if (max == 100) return contact ? 0 : 99;
    return 0;
  }
}

Creature _creature(
  String speciesId, {
  String move = 'investida',
  int level = 50,
  int hp = 500,
  Nature nature = Nature.adamant,
  bool shiny = false,
}) =>
    Creature(
      speciesId: speciesId,
      level: level,
      xp: 0,
      hp: hp,
      moves: [MoveSlot(move, Data.moves[move]!.pp)],
      ivHp: 31,
      ivAtk: 31,
      ivDef: 31,
      ivSpAtk: 31,
      ivSpDef: 31,
      ivSpd: 31,
      nature: nature,
      shiny: shiny,
    );

Battle _battle(Creature player, Creature enemy, {Random? rng}) {
  final s = GameState.newGame()..team.add(player);
  return Battle(
    playerTeam: s.team,
    enemyTeam: [enemy],
    state: s,
    rng: rng ?? _SeqRandom(),
    ruleset: gen3Ruleset,
  );
}

int _dealt(Creature atk, Creature def) {
  final b = _battle(atk, def);
  b.start();
  final before = def.hp;
  b.fight(0);
  return before - def.hp;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
  });

  test('conteúdo: 12 habilidades e todas as espécies têm uma', () {
    expect(Data.abilities.length, 12);
    expect(Data.species['brasito']!.ability, 'blaze');
    expect(Data.species['abissal']!.ability, 'water_absorb');
    expect(Data.species['floco']!.ability, 'thick_fat');
    expect(Data.species['pedrita']!.ability, 'intimidate');
    const kinds = {
      'pinchBoost',
      'contactStatus',
      'intimidate',
      'levitate',
      'damageReduction',
      'guts',
      'absorb',
    };
    for (final a in Data.abilities.values) {
      expect(kinds, contains(a.kind));
      expect(a.species, isNotEmpty);
    }
    for (final sp in Data.species.values) {
      expect(sp.ability, isNotEmpty, reason: sp.id);
      expect(Data.abilities, contains(sp.ability));
    }
  });

  test('bagas estão no catálogo e no bolso de itens', () {
    for (final id in [
      'oran_berry',
      'sitrus_berry',
      'cheri_berry',
      'chesto_berry',
      'pecha_berry',
      'rawst_berry',
    ]) {
      final item = Data.items[id];
      expect(item, isNotNull, reason: id);
      expect(item!.category, 'berry');
      expect(item.pocket, 'items');
    }
  });

  test('save v4 preserva o item segurado e equipar devolve o anterior', () {
    final c = _creature('brasito');
    c.heldItem = 'oran_berry';
    final copy = Creature.fromJson(c.toJson());
    expect(copy.heldItem, 'oran_berry');

    final s = GameState.newGame()..team.add(c);
    s.addItem('sitrus_berry', 1);
    expect(s.equipHeldItem(c, 'sitrus_berry'), isTrue);
    expect(c.heldItem, 'sitrus_berry');
    expect(s.itemCount('oran_berry'), 1);
    expect(s.itemCount('sitrus_berry'), 0);
  });

  test('save antigo sem held carrega vazio', () {
    final c = Creature.fromJson({
      'species': 'brasito',
      'level': 5,
      'moves': const [],
    });
    expect(c.heldItem, '');
  });

  test('Chama aumenta golpe de Fogo com HP baixo', () {
    final move = _creature('brasito', move: 'brasa', hp: 500);
    final low = _creature('brasito', move: 'brasa', hp: 10);
    final def = _creature('folhinha');
    expect(_dealt(low, def), greaterThan(_dealt(move, def)));
  });

  test('Tenacidade aumenta o Ataque físico quando há status', () {
    final healthy = _creature('pipiu');
    final poisoned = _creature('pipiu')..status = Status.poison;
    final def = _creature('folhinha');
    expect(_dealt(poisoned, def), greaterThan(_dealt(healthy, def)));
  });

  test('Levitação anula golpe de Terra', () {
    final atk = _creature('brasito', move: 'terremoto');
    final def = _creature('fumacinha');
    final b = _battle(atk, def);
    b.start();
    final before = def.hp;
    b.fight(0);
    expect(def.hp, before);
  });

  test('Intimidação reduz o Ataque ao entrar', () {
    final b = _battle(_creature('brasito'), _creature('pedrita'));
    b.start();
    expect(b.stage(Side.player, StatKind.attack), -1);
  });

  test('Absorção de Água cura em vez de causar dano', () {
    final atk = _creature('gotinha', move: 'jato');
    final def = _creature('abissal', hp: 50);
    final b = _battle(atk, def);
    b.start();
    b.fight(0);
    expect(def.hp, greaterThan(50));
  });

  test('Estática pode paralisar quem usa golpe de contato', () {
    final atk = _creature('brasito');
    final def = _creature('faisca', move: 'agilidade');
    final b = _battle(atk, def, rng: _SeqRandom(contact: true));
    b.start();
    b.fight(0);
    expect(atk.status, Status.paralysis);
  });

  test('Baga Oran cura quando o HP está baixo e é consumida', () {
    final c = _creature('brasito', move: 'agilidade', hp: 10)
      ..heldItem = 'oran_berry';
    final b = _battle(c, _creature('folhinha', move: 'agilidade'));
    b.start();
    b.fight(0);
    expect(c.hp, 20);
    expect(c.heldItem, '');
  });

  test('Baga Cheri cura paralisia e é consumida', () {
    final c = _creature('brasito', move: 'agilidade')
      ..heldItem = 'cheri_berry'
      ..status = Status.paralysis;
    final b = _battle(c, _creature('folhinha', move: 'agilidade'));
    b.start();
    b.fight(0);
    expect(c.status, Status.none);
    expect(c.heldItem, '');
  });
}
