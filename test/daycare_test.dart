import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/daycare_logic.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';

NpcDef _daycareNpc() => Maps.all['daycare']!.npcs
    .singleWhere((n) => n.properties['textId'] == 'TEXT_DAYCARE_GENTLEMAN');

Creature _mon(String id, int level) => Creature.create(id, level);

MoveSlot _slot(String id) => MoveSlot(id, Data.moves[id]!.pp);

void _addMove(Creature c, String id) => c.moves.add(_slot(id));

Creature _almostNextLevel(Creature c) {
  final next = c.level + 1;
  c.level = next - 1;
  c.xp = Data.xpForLevel(next, c.growth) - 1;
  return c;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await Maps.load();
  });

  group('Creche Pokémon — dados e regras', () {
    test('NPC do Daycare está ligado ao TEXT_DAYCARE_GENTLEMAN', () {
      final map = Maps.all['daycare']!;
      final npc = _daycareNpc();
      expect(npc.properties['originalSprite'], 'SPRITE_GENTLEMAN');
      expect(npc.role, NpcRole.talk);
      expect(map.npcs, contains(npc));
      expect(Data.string('daycare_intro'), contains('CRECHE'));
      Data.language = 'en';
      expect(Data.string('daycare_intro'), contains('DAYCARE'));
      Data.language = 'pt';
    });

    test('recusa depósito com um só POKéMON ou que conhece golpe HM', () {
      final state = GameState.newGame();
      final logic = DaycareLogic(state);
      final only = _mon('bulbasaur', 5);
      state.team.add(only);
      expect(logic.canDeposit(0), isFalse);
      expect(logic.deposit(0), isFalse);
      expect(state.daycareMon, isNull);

      final pidgey = _mon('pidgey', 5);
      final hm = Data.tms.values.firstWhere((tm) => tm.hm).move;
      state.team.add(pidgey);
      _addMove(pidgey, hm);
      expect(logic.canDeposit(1), isFalse);
      expect(logic.deposit(1), isFalse);
      expect(state.team, hasLength(2));

      logic.deposit(0);
      expect(state.daycareMon, same(only));
      expect(state.daycareStartLevel, 5);
      expect(state.team, [same(pidgey)]);
    });

    test('cada passo soma 1 EXP e a taxa é (níveis + 1) × ¥100', () {
      final state = GameState.newGame();
      final logic = DaycareLogic(state);
      state.team.addAll([_mon('bulbasaur', 5), _mon('pidgey', 5)]);
      expect(logic.quote(), isNull);
      logic.deposit(0);
      final q0 = logic.quote()!;
      expect(q0.grown, 0);
      expect(q0.cost, 100);

      state.daycareMon!.xp = Data.xpForLevel(6, state.daycareMon!.growth) - 1;
      state.team.add(_mon('rattata', 3));
      state.team.add(_mon('caterpie', 3));
      state.team.add(_mon('weedle', 3));
      final before = state.daycareMon!.xp;
      logic.tickStep();
      expect(state.daycareMon!.xp, before + 1);
      final q1 = logic.quote()!;
      expect(q1.level, 6);
      expect(q1.grown, 1);
      expect(q1.cost, 200);

      final cap = Data.xpForLevel(100, state.daycareMon!.growth);
      state.daycareMon!.xp = cap - 1;
      logic.tickStep();
      logic.tickStep();
      expect(state.daycareMon!.xp, cap);
      expect(logic.quote()!.level, 100);
    });

    test('retirada atualiza nível, cura HP e aprende golpe esquecendo o 1º',
        () {
      final state = GameState.newGame();
      final logic = DaycareLogic(state);
      final bulba = _almostNextLevel(_mon('bulbasaur', 6));
      bulba.moves
        ..clear()
        ..addAll([
          _slot('tackle'),
          _slot('growl'),
          _slot('ember'),
          _slot('fury_attack')
        ]);
      bulba.hp = 1;
      state.team.addAll([bulba, _mon('pidgey', 5)]);
      logic.deposit(0);
      logic.tickStep();

      final back = logic.withdraw()!;
      expect(back.level, 7);
      expect(back.hp, back.maxHp);
      expect(back.moves.map((m) => m.id), [
        'growl',
        'ember',
        'fury_attack',
        'leech_seed',
      ]);
      expect(back.moves.last.pp, Data.moves['leech_seed']!.pp);
      expect(state.team, contains(back));
      expect(state.daycareMon, isNull);
      expect(state.daycareStartLevel, 0);
    });
  });

  group('Creche Pokémon — interação', () {
    test('fluxo de depósito pelo NPC', () {
      final c = GameController();
      addTearDown(c.dispose);
      c.state.team.addAll([_mon('bulbasaur', 5), _mon('pidgey', 5)]);

      c.interactNpc(_daycareNpc());
      expect(c.dialog!.choices, ['SIM', 'NÃO']);
      c.closeDialog(0);
      expect(c.dialog!.pages.single, contains('Qual POKéMON'));
      expect(c.dialog!.choices, ['BULBASAUR', 'PIDGEY', 'CANCELAR']);

      c.closeDialog(1);
      expect(c.state.team, hasLength(1));
      expect(c.state.daycareMon!.speciesId, 'pidgey');
      expect(c.dialog!.pages, hasLength(2));
      expect(c.dialog!.pages.first, contains('PIDGEY'));
      expect(c.dialog!.pages.last, contains('daqui a pouco'));
    });

    test('recusa por um só POKéMON, cancelamento e HM', () {
      final c = GameController();
      addTearDown(c.dispose);

      c.state.team.add(_mon('bulbasaur', 5));
      c.interactNpc(_daycareNpc());
      c.closeDialog(0);
      expect(c.dialog!.pages.single, contains('só tem um'));
      expect(c.state.daycareMon, isNull);

      c.state.team.add(_mon('pidgey', 5));
      c.interactNpc(_daycareNpc());
      c.closeDialog(1);
      expect(c.dialog!.pages.single, contains('volte sempre'));
      expect(c.state.daycareMon, isNull);

      c.interactNpc(_daycareNpc());
      c.closeDialog(0);
      c.closeDialog(2);
      expect(c.dialog!.pages.single, contains('volte sempre'));
      expect(c.state.daycareMon, isNull);

      final hm = Data.tms.values.firstWhere((tm) => tm.hm).move;
      _addMove(c.state.team.first, hm);
      c.interactNpc(_daycareNpc());
      c.closeDialog(0);
      c.closeDialog(0);
      expect(c.dialog!.pages.single, contains('golpe HM'));
      expect(c.state.daycareMon, isNull);
      expect(c.state.team, hasLength(2));
    });

    test('retirada cobra a taxa, devolve o POKéMON e aceita recusar', () {
      final c = GameController();
      addTearDown(c.dispose);
      c.state.money = 500;
      final bulba = _almostNextLevel(_mon('bulbasaur', 6));
      bulba.moves
        ..clear()
        ..addAll([
          _slot('tackle'),
          _slot('growl'),
          _slot('ember'),
          _slot('fury_attack')
        ]);
      c.state.team.addAll([bulba, _mon('pidgey', 5)]);
      final logic = DaycareLogic(c.state);
      logic.deposit(0);
      c.tickDaycareStep();

      c.interactNpc(_daycareNpc());
      expect(c.dialog!.pages, hasLength(2));
      expect(c.dialog!.pages.first, contains('cresceu'));
      expect(c.dialog!.pages.last, contains('¥200'));
      expect(c.dialog!.choices, ['SIM', 'NÃO']);
      c.closeDialog(1);
      expect(c.dialog!.pages.single, contains('volte sempre'));
      expect(c.state.money, 500);
      expect(c.state.daycareMon, isNotNull);

      c.interactNpc(_daycareNpc());
      c.closeDialog(0);
      expect(c.state.money, 300);
      expect(c.state.daycareMon, isNull);
      expect(c.state.team, hasLength(2));
      expect(c.state.team.last.speciesId, 'bulbasaur');
      expect(c.state.team.last.level, 7);
      expect(c.state.team.last.moves.last.id, 'leech_seed');
      expect(c.dialog!.pages.first, contains('Aqui está'));
      expect(c.dialog!.pages.last, contains('de volta'));
    });

    test('sem espaço no time ou sem dinheiro mantém o POKéMON na creche', () {
      final c = GameController();
      addTearDown(c.dispose);
      c.state.money = 500;
      c.state.team.addAll([_mon('bulbasaur', 5), _mon('pidgey', 5)]);
      final logic = DaycareLogic(c.state);
      logic.deposit(0);
      _almostNextLevel(c.state.daycareMon!);
      c.tickDaycareStep();

      for (var i = 0; i < 5; i++) {
        c.state.team.add(_mon('pidgey', 5));
      }
      expect(c.state.team, hasLength(6));
      c.interactNpc(_daycareNpc());
      expect(c.dialog!.pages.last, contains('não tem espaço'));
      expect(c.dialog!.choices, isEmpty);
      expect(c.state.daycareMon, isNotNull);
      expect(c.state.money, 500);

      c.state.team.removeLast();
      c.state.money = 50;
      c.interactNpc(_daycareNpc());
      c.closeDialog(0);
      expect(c.dialog!.pages.single, contains('dinheiro suficiente'));
      expect(c.state.daycareMon, isNotNull);
      expect(c.state.money, 50);
      expect(c.state.team, hasLength(5));
    });

    test('retirada sem crescimento ainda custa ¥100 e mostra mais tempo', () {
      final c = GameController();
      addTearDown(c.dispose);
      c.state.money = 100;
      c.state.daycareMon = _mon('pidgey', 5);
      c.state.daycareStartLevel = 5;
      c.state.team.add(_mon('rattata', 4));

      c.interactNpc(_daycareNpc());
      expect(c.dialog!.pages.first, contains('mais tempo'));
      expect(c.dialog!.pages.last, contains('¥100'));
      c.closeDialog(0);
      expect(c.state.money, 0);
      expect(c.state.daycareMon, isNull);
      expect(c.dialog!.pages.first, contains('Aqui está'));
    });
  });
}
