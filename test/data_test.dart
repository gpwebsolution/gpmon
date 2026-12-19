import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/exp_gen1.dart';
import 'package:gpmon/game/app_state.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';
import 'package:gpmon/game/options.dart';
import 'package:gpmon/game/save_storage.dart';
import 'package:gpmon/game/script/scripts.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  setUp(() {
    SaveService.storage = MemorySaveStorage();
  });

  group('dados', () {
    test('15 tipos e matriz completa', () {
      expect(ElementType.values.length, 15);
      for (final atk in ElementType.values) {
        for (final def in ElementType.values) {
          final m = typeMultiplier(atk, def);
          expect(m, anyOf(0.0, 0.5, 1.0, 2.0));
        }
      }
      expect(typeMultiplier(ElementType.fire, ElementType.grass), 2.0);
      expect(typeMultiplier(ElementType.ghost, ElementType.psychic), 0.0);
      expect(typeMultiplier(ElementType.electric, ElementType.ground), 0.0);
      expect(typeMultiplier(ElementType.normal, ElementType.rock), 0.5);
      expect(
          typeMultiplierAgainst(
            ElementType.fire,
            const [ElementType.grass, ElementType.rock],
          ),
          1.0);
    });

    test('espécies, golpes e itens referenciados existem', () {
      expect(Data.species.length, greaterThanOrEqualTo(6));
      expect(Data.moves.containsKey('tackle'), isTrue);
      expect(Data.struggle.id, 'struggle');
      for (final sp in Data.species.values) {
        for (final learn in sp.learnset) {
          expect(Data.moves.containsKey(learn.move), isTrue,
              reason: '${sp.id} aprende ${learn.move}');
        }
        for (final evo in sp.evolutions) {
          expect(Data.species.containsKey(evo.to), isTrue,
              reason: '${sp.id} evolui para ${evo.to}');
        }
        expect(sp.captureRate, inInclusiveRange(1, 255));
      }
      for (final starter in Data.starters) {
        expect(Data.species.containsKey(starter), isTrue);
      }
      for (final trainer in Data.trainers.values) {
        for (final mon in trainer.team) {
          if (mon.species != 'rivalStarter') {
            expect(Data.species.containsKey(mon.species), isTrue);
          }
        }
      }
    });

    test('efeitos declarativos são derivados para o motor atual', () {
      final brasa = Data.moves['ember']!;
      expect(brasa.effects.single.kind, 'inflictStatus');
      expect(brasa.inflicts, Status.burn);
      expect(brasa.inflictChance, 10);

      final furia = Data.moves['fury_attack']!;
      expect(furia.multiHit, isTrue);
      expect(furia.minHits, 2);
      expect(furia.maxHits, 5);

      final impulso = Data.moves['take_down']!;
      expect(impulso.recoil, 25);

      final agilidade = Data.moves['agility']!;
      expect(agilidade.stat, StatKind.speed);
      expect(agilidade.statDelta, 2);
      expect(agilidade.targetSelf, isTrue);
    });

    test('Item.ballKind cobre ids v1 e o campo effect.ball da Gen 1', () {
      Item make(String id, [Map<String, dynamic> effect = const {}]) => Item(
            id: id,
            name: id,
            desc: '',
            category: 'poke_ball',
            effect: effect,
          );
      expect(make('poke_ball').ballKind, 'poke');
      expect(make('ball_great').ballKind, 'great');
      expect(make('ball_ultra').ballKind, 'ultra');
      expect(make('master_ball').ballKind, 'master');
      expect(make('great_ball').ballKind, 'great');
      expect(make('ultra_ball').ballKind, 'ultra');
      expect(make('master_ball').ballKind, 'master');
      expect(make('qualquer', {'ball': 'ultra'}).ballKind, 'ultra');
      expect(Data.items['poke_ball']!.ballKind, 'poke');
    });

    test('medicina fora de batalha usa o efeito do item', () {
      final ctrl = GameController();
      addTearDown(ctrl.dispose);
      final mon = Creature.create('bulbasaur', 5)..hp = 5;
      ctrl.state.team.add(mon);

      final before = ctrl.state.itemCount('potion');
      final healed = ctrl.useMedicineOutside(mon, 'potion');
      expect(mon.hp, greaterThan(5));
      expect(ctrl.state.itemCount('potion'), before - 1);
      expect(healed, contains('recuperou'));

      mon.status = Status.poison;
      ctrl.state.addItem('antidote', 1);
      final cured = ctrl.useMedicineOutside(mon, 'antidote');
      expect(mon.status, Status.none);
      expect(cured, contains('curado'));
      expect(ctrl.state.itemCount('antidote'), 0);

      mon.hp = 0;
      ctrl.state.addItem('max_revive', 1);
      final revived = ctrl.useMedicineOutside(mon, 'max_revive');
      expect(mon.hp, mon.maxHp);
      expect(revived, contains('revivido'));
      expect(ctrl.state.itemCount('max_revive'), 0);

      expect(
          ctrl.useMedicineOutside(mon, 'potion'), contains('Não terá efeito'));
    });

    test('xpForLevel cobre as 6 curvas da Gen 1', () {
      const cases = {
        Growth.fast: GrowthRate.fast,
        Growth.medium: GrowthRate.mediumFast,
        Growth.slow: GrowthRate.slow,
        Growth.mediumSlow: GrowthRate.mediumSlow,
        Growth.slightlyFast: GrowthRate.slightlyFast,
        Growth.slightlySlow: GrowthRate.slightlySlow,
      };
      for (final entry in cases.entries) {
        expect(Data.xpForLevel(50, entry.key),
            ExpGen1.expForLevel(entry.value, 50),
            reason: '${entry.key}');
        expect(Data.xpForLevel(100, entry.key),
            ExpGen1.expForLevel(entry.value, 100));
        expect(GrowthX.fromId(entry.key.id), entry.key);
      }
    });

    test('versões Red e Blue têm encontros e prêmios distintos', () {
      final red = Data.encountersFor('red');
      final blue = Data.encountersFor('blue');
      expect(red, hasLength(57));
      expect(blue, hasLength(57));
      final redRoute22 = red['route_22']!.slots.map((s) => s.species).toList();
      final blueRoute22 =
          blue['route_22']!.slots.map((s) => s.species).toList();
      expect(redRoute22.where((s) => s == 'nidoranm').length, 3);
      expect(redRoute22.where((s) => s == 'nidoranf').length, 2);
      expect(blueRoute22.where((s) => s == 'nidoranm').length, 2);
      expect(blueRoute22.where((s) => s == 'nidoranf').length, 3);

      expect(Data.prizesFor('red').keys.toSet(), {'mon1', 'mon2', 'tms'});
      expect(Data.prizesFor('blue').keys.toSet(), {'mon1', 'mon2', 'tms'});
      final blueV1 = Data.prizeVendorForTextId(
        'TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_1',
        version: 'blue',
      )!;
      expect(
        blueV1.prizes.map((p) => '${p.species}:${p.level}:${p.price}'),
        ['abra:6:120', 'clefairy:12:750', 'nidorino:17:1200'],
      );
      final blueV2 = Data.prizeVendorForTextId(
        'TEXT_GAMECORNERPRIZEROOM_PRIZE_VENDOR_2',
        version: 'blue',
      )!;
      expect(
        blueV2.prizes.map((p) => '${p.species}:${p.level}:${p.price}'),
        ['pinsir:20:2500', 'dratini:24:4600', 'porygon:18:6500'],
      );
    });
  });

  group('estado e save v2', () {
    test('round-trip do GameState v2 preserva campos novos', () {
      final s = GameState.newGame()
        ..playerName = 'ANA'
        ..rivalName = 'BIA'
        ..money = 1234
        ..coins = 250
        ..badges = 3
        ..playTimeSeconds = 3661;
      s.team.add(Creature.create('bulbasaur', 9));
      s.registerSeen('squirtle');
      s.registerOwned('caterpie');
      s.addItem('super_potion', 2);
      s.boxes[2].add(Creature.create('squirtle', 4));
      s.currentBox = 2;
      s.flags.add('starter');
      s.options['classicMode'] = true;
      s.hallOfFame.add({
        'name': 'ANA',
        'team': ['bulbasaur']
      });

      final r = GameState.fromJson(s.toJson());
      expect(r.playerName, 'ANA');
      expect(r.rivalName, 'BIA');
      expect(r.money, 1234);
      expect(r.coins, 250);
      expect(r.badges, 3);
      expect(r.playTimeSeconds, 3661);
      expect(r.team.first.speciesId, 'bulbasaur');
      expect(r.boxes[2].first.speciesId, 'squirtle');
      expect(r.currentBox, 2);
      expect(r.dexSeen, contains('squirtle'));
      expect(r.dexOwned, contains('caterpie'));
      expect(r.itemCount('super_potion'), 3);
      expect(r.flags, contains('starter'));
      expect(r.options['classicMode'], isTrue);
      expect(r.hallOfFame, hasLength(1));
    });

    test('save v2 antigo com EV 252 e sem dvh carrega sem exceção', () {
      final creature = {
        'species': 'bulbasaur',
        'level': 20,
        'xp': Data.xpForLevel(20, Growth.medium),
        'hp': 50,
        'moves': [
          {'id': 'tackle', 'pp': 35}
        ],
        'status': 'none',
        'sleep': 0,
        'nickname': '',
        'dva': 15,
        'dvd': 0,
        'dvs': 0,
        'dvspe': 0,
        'evh': 252,
        'eva': 252,
        'evd': 252,
        'evs': 252,
        'evspe': 252,
      };
      final raw = {
        'saveVersion': 2,
        'mapId': 'village',
        'x': 4,
        'y': 12,
        'dir': 0,
        'team': [creature],
        'boxes': const <Object>[],
        'items': {'poke_ball': 1},
        'options': {'volumeBgm': 0.25},
      };
      final s = GameState.fromJson(raw);
      final c = s.team.first;
      expect(c.evAtk, 252);
      expect(c.dvAtk, 15);
      // DV de HP vem derivado (Ataque ímpar => bit 3).
      expect(c.maxHp, greaterThan(0));
      final back = Creature.fromJson(c.toJson());
      expect(back.toJson()['dvh'], c.toJson()['dvh']);
      expect(s.options['volumeBgm'], 0.25);
      expect(s.options['volumeSfx'], isNotNull);
    });

    test('save em 3 slots e listagem', () async {
      final a = GameState.newGame()..playerName = 'SLOT0';
      final b = GameState.newGame()
        ..playerName = 'SLOT2'
        ..money = 4321;
      expect(await SaveService.save(a, slot: 0), isTrue);
      expect(await SaveService.save(b, slot: 2), isTrue);
      final slots = await SaveService.listSlots();
      expect(slots[0]?.playerName, 'SLOT0');
      expect(slots[1], isNull);
      expect(slots[2]?.playerName, 'SLOT2');
      expect(slots[2]?.money, 4321);
      final loaded = await SaveService.load(slot: 2);
      expect(loaded?.playerName, 'SLOT2');
      expect(loaded?.money, 4321);
      expect(await SaveService.delete(2), isTrue);
      expect(await SaveService.load(slot: 2), isNull);
    });

    test('save v6 normaliza opções inválidas sem perder valores válidos',
        () async {
      final s = GameState.newGame()
        ..options = {
          'textSpeed': 123,
          'colorMode': 'gb',
          'volumeBgm': 0.25,
          'volumeSfx': 'alto',
          'language': 'en',
          'dayNight': true,
          'extra': 'ok',
        };
      expect(await SaveService.save(s, slot: 0), isTrue);
      final loaded = await SaveService.load(slot: 0);
      expect(loaded, isNotNull);
      expect(loaded!.options['textSpeed'], textSpeedMedium);
      expect(loaded.options['colorMode'], colorModeGb);
      expect(loaded.options['volumeBgm'], 0.25);
      expect(loaded.options['volumeSfx'], 0.80);
      expect(loaded.options['language'], languageEn);
      expect(loaded.options['dayNight'], isTrue);
      expect(loaded.options['weather'], isFalse);
      expect(loaded.options['extra'], 'ok');

      final ctrl = GameController()..state = loaded;
      addTearDown(ctrl.dispose);
      expect(ctrl.textSpeed, textSpeedMedium);
      expect(ctrl.colorMode, colorModeGb);
      expect(ctrl.language, languageEn);
    });

    test('save v1 antigo é descartado (D5)', () async {
      await SaveService.storage.write(
        'gpmon_save_v1',
        jsonEncode({
          'mapId': 'route1',
          'team': [Creature.create('bulbasaur', 8).toJson()],
          'items': {'potion': 2},
        }),
      );
      expect(await SaveService.hasSave(), isFalse);
      expect(await SaveService.load(slot: 0), isNull);
    });

    test('save v4 é descartado e registra a versão', () async {
      final old = GameState.newGame().toJson()..['saveVersion'] = 4;
      await SaveService.storage.write(
        'gpmon_save_v2_slot0',
        jsonEncode({'savedAt': 0, 'state': old}),
      );
      SaveService.lastDiscardedSaveVersion = null;
      expect(await SaveService.load(slot: 0), isNull);
      expect(SaveService.lastDiscardedSaveVersion, 4);
    });

    test('backup .bak recupera save corrompido e some ao apagar', () async {
      final dir = Directory.systemTemp.createTempSync('gpmon_save_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final previous = SaveService.storage;
      SaveService.storage = FileSaveStorage(dir);
      addTearDown(() => SaveService.storage = previous);

      final a = GameState.newGame()..playerName = 'ANTIGO';
      final b = GameState.newGame()..playerName = 'NOVO';
      expect(await SaveService.save(a, slot: 0), isTrue);
      expect(await SaveService.save(b, slot: 0), isTrue);

      final main = File('${dir.path}/gpmon_save_v2_slot0.json');
      final bak = File('${dir.path}/gpmon_save_v2_slot0.bak');
      expect(main.existsSync(), isTrue);
      expect(bak.existsSync(), isTrue);

      // Corrompe o principal: a leitura cai no backup atômico.
      main.writeAsStringSync('{corrompido');
      final recovered = await SaveService.load(slot: 0);
      expect(recovered?.playerName, 'ANTIGO');

      expect(await SaveService.delete(0), isTrue);
      expect(main.existsSync(), isFalse);
      expect(bak.existsSync(), isFalse);
      expect(await SaveService.load(slot: 0), isNull);
    });

    test('checksum rejeita save adulterado', () async {
      final dir = Directory.systemTemp.createTempSync('gpmon_checksum_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final previous = SaveService.storage;
      SaveService.storage = FileSaveStorage(dir);
      addTearDown(() => SaveService.storage = previous);

      final state = GameState.newGame()..playerName = 'ORIGINAL';
      expect(await SaveService.save(state, slot: 0), isTrue);
      final file = File('${dir.path}/gpmon_save_v2_slot0.json');
      final envelope =
          jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      (envelope['state'] as Map<String, dynamic>)['playerName'] = 'HACKEADO';
      file.writeAsStringSync(jsonEncode(envelope));

      expect(await SaveService.load(slot: 0), isNull);
    });

    test('save v6 é migrado para v10 e assume a versão Red', () async {
      await SaveService.save(
        GameState.newGame()..playerName = 'V6',
        slot: 0,
      );
      final key = 'gpmon_save_v2_slot0';
      final raw = await SaveService.storage.read(key);
      final envelope = jsonDecode(raw!) as Map<String, dynamic>;
      final state = Map<String, dynamic>.from(envelope['state'] as Map);
      state['saveVersion'] = 6;
      state.remove('gameVersion');
      envelope['state'] = state;
      envelope['checksum'] = _fnv(jsonEncode(state));
      await SaveService.storage.write(key, jsonEncode(envelope));

      SaveService.lastDiscardedSaveVersion = null;
      final loaded = await SaveService.load(slot: 0);
      expect(loaded, isNotNull);
      expect(loaded!.saveVersion, 10);
      expect(loaded.gameVersion, 'red');
      expect(loaded.testMode, isFalse);
      expect(loaded.playerName, 'V6');
      expect(loaded.daycareMon, isNull);
      expect(SaveService.lastDiscardedSaveVersion, isNull);
    });

    test('save v7 é migrado para v10 sem perder dados', () async {
      await SaveService.save(GameState.newGame()..playerName = 'V7', slot: 0);
      final key = 'gpmon_save_v2_slot0';
      final raw = await SaveService.storage.read(key);
      final envelope = jsonDecode(raw!) as Map<String, dynamic>;
      final state = Map<String, dynamic>.from(envelope['state'] as Map);
      state['saveVersion'] = 7;
      state.remove('daycare');
      envelope['state'] = state;
      envelope['checksum'] = _fnv(jsonEncode(state));
      await SaveService.storage.write(key, jsonEncode(envelope));

      final loaded = await SaveService.load(slot: 0);
      expect(loaded, isNotNull);
      expect(loaded!.saveVersion, 10);
      expect(loaded.playerName, 'V7');
      expect(loaded.testMode, isFalse);
      expect(loaded.daycareMon, isNull);
      expect(loaded.daycareStartLevel, 0);
    });

    test('save v8 da versão Azul preserva a versão e vira v10', () async {
      await SaveService.save(GameState.newGame(gameVersion: 'blue'), slot: 0);
      final key = 'gpmon_save_v2_slot0';
      final raw = await SaveService.storage.read(key);
      final envelope = jsonDecode(raw!) as Map<String, dynamic>;
      final state = Map<String, dynamic>.from(envelope['state'] as Map);
      state['saveVersion'] = 8;
      state.remove('testMode');
      envelope['state'] = state;
      envelope['checksum'] = _fnv(jsonEncode(state));
      await SaveService.storage.write(key, jsonEncode(envelope));

      final loaded = await SaveService.load(slot: 0);
      expect(loaded, isNotNull);
      expect(loaded!.saveVersion, 10);
      expect(loaded.gameVersion, 'blue');
      expect(loaded.testMode, isFalse);
    });

    test('save v8 preserva a criatura na Creche Pokémon', () async {
      final state = GameState.newGame();
      final mon = Creature.create('pidgey', 5)..xp = 137;
      state
        ..daycareMon = mon
        ..daycareStartLevel = 5;
      await SaveService.save(state, slot: 0);

      final loaded = await SaveService.load(slot: 0);
      expect(loaded, isNotNull);
      expect(loaded!.daycareMon!.speciesId, 'pidgey');
      expect(loaded.daycareMon!.xp, 137);
      expect(loaded.daycareStartLevel, 5);
    });

    test('save v6 sem checksum ou sem envelope é rejeitado', () async {
      final dir = Directory.systemTemp.createTempSync('gpmon_checksum_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final previous = SaveService.storage;
      SaveService.storage = FileSaveStorage(dir);
      addTearDown(() => SaveService.storage = previous);

      final state = GameState.newGame()..playerName = 'ORIGINAL';
      expect(await SaveService.save(state, slot: 0), isTrue);
      final file = File('${dir.path}/gpmon_save_v2_slot0.json');
      final envelope =
          jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      envelope.remove('checksum');
      file.writeAsStringSync(jsonEncode(envelope));
      expect(await SaveService.load(slot: 0), isNull);

      file.writeAsStringSync(jsonEncode(state.toJson()));
      expect(await SaveService.load(slot: 0), isNull);
    });

    test('autosave grava fora de batalha/cutscene e permite continuar',
        () async {
      final c = GameController()..newGame();
      addTearDown(c.dispose);
      c.state.team.add(Creature.create('bulbasaur', 5));

      expect(await c.autosave(), isTrue);
      expect(c.hasSave, isTrue);
      expect(c.saveSlots[0], isNotNull);
      final saved = await SaveService.load(slot: 0);
      expect(saved?.team.first.speciesId, 'bulbasaur');

      // Diálogo/script = cutscene: não grava.
      c.dialog = DialogRequest(['cena']);
      c.screens.push(AppScreen.dialog);
      expect(await c.autosave(), isFalse);
      c.dialog = null;
      c.screens.pop();

      // Sem jogo em andamento também não grava.
      final idle = GameController();
      addTearDown(idle.dispose);
      expect(await idle.autosave(), isFalse);
    });
  });
}

int _fnv(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash;
}
