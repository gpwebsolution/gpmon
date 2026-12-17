import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/models.dart';

NpcDef _tradeNpc(TradeDef trade) => NpcDef(
      id: 'npc_${trade.textId}',
      x: 1,
      y: 1,
      properties: {'textId': trade.textId},
    );

TradeDef _trade(String id) => Data.trades[id]!;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.loadGen1();
    await Maps.loadGen1();
  });

  test('trades.json traz as 10 trocas do Red, 9 ligadas a NPCs', () {
    expect(Data.trades, hasLength(10));
    expect(
      Data.trades.keys.toSet(),
      {
        'terry',
        'marcel',
        'chikuchiku',
        'sailor',
        'dux',
        'marc',
        'lola',
        'doris',
        'crinkles',
        'spot',
      },
    );
    final used = Data.trades.values.where((t) => t.textId != null).toList();
    expect(used, hasLength(9));
    expect(_trade('chikuchiku').textId, isNull);
    expect(Data.tradeForTextId('TEXT_NAO_EXISTE'), isNull);

    final textIds = <String>{
      for (final map in Maps.all.values)
        for (final npc in map.npcs)
          if (npc.properties['textId'] is String)
            npc.properties['textId'] as String,
    };
    for (final trade in used) {
      expect(Data.species, contains(trade.giveSpecies));
      expect(Data.species, contains(trade.receiveSpecies));
      expect(textIds, contains(trade.textId), reason: trade.id);
      expect(Data.tradeForTextId(trade.textId), same(trade));
    }
    expect(_trade('marcel').giveSpecies, 'abra');
    expect(_trade('marcel').receiveSpecies, 'mrmime');
    expect(_trade('marcel').nickname, 'MARCEL');
    expect(_trade('marcel').dialogSet, 'casual');
    expect(_trade('lola').dialogSet, 'evolution');
    expect(_trade('spot').giveSpecies, 'nidoranm');
    expect(_trade('spot').receiveSpecies, 'nidoranf');
  });

  test('NÃO recusa a troca sem mudar a equipe', () {
    final c = GameController();
    addTearDown(c.dispose);
    final trade = _trade('marcel');
    c.state.team.add(Creature.create('abra', 12));

    c.interactNpc(_tradeNpc(trade));
    expect(c.dialog!.choices, ['SIM', 'NÃO']);
    expect(c.dialog!.pages.single, contains('ABRA'));
    expect(c.dialog!.pages.single, contains('MR.MIME'));

    c.closeDialog(1);
    expect(c.dialog!.pages.single, contains('Ah, que pena'));
    expect(c.dialog!.choices, isEmpty);
    expect(c.state.team.single.speciesId, 'abra');
    expect(c.state.flags, isNot(contains('event_traded_marcel')));
  });

  test('SIM sem a espécie certa mostra a fala de erro e não troca', () {
    final c = GameController();
    addTearDown(c.dispose);
    final trade = _trade('marcel');
    c.state.team.add(Creature.create('pidgey', 9));

    c.interactNpc(_tradeNpc(trade));
    c.closeDialog(0);

    expect(c.dialog!.pages.single, contains('Esse não'));
    expect(c.dialog!.pages.single, contains('ABRA'));
    expect(c.state.team.single.speciesId, 'pidgey');
    expect(c.state.flags, isNot(contains('event_traded_marcel')));
  });

  test('só troca criatura da equipe, nunca da caixa', () {
    final c = GameController();
    addTearDown(c.dispose);
    final trade = _trade('dux');
    c.state.boxes[0].add(Creature.create('spearow', 8));

    c.interactNpc(_tradeNpc(trade));
    c.closeDialog(0);

    expect(c.dialog!.pages.single, contains('SPEAROW'));
    expect(c.state.boxes[0].single.speciesId, 'spearow');
    expect(c.state.team, isEmpty);
    expect(c.state.dexOwned, isNot(contains('farfetchd')));
  });

  test('troca bem-sucedida preserva nível, aplica apelido e marca a flag', () {
    final c = GameController();
    addTearDown(c.dispose);
    final trade = _trade('marcel');
    final abra = Creature.create('abra', 17)..nickname = 'MEUABRA';
    c.state.team.add(abra);

    c.interactNpc(_tradeNpc(trade));
    c.closeDialog(0);

    expect(c.dialog!.pages, hasLength(3));
    expect(c.dialog!.pages[0], contains('cabo'));
    expect(c.dialog!.pages[1], contains('ABRA'));
    expect(c.dialog!.pages[1], contains('MR.MIME'));
    expect(c.dialog!.pages[2], 'Valeu!');
    expect(c.dialog!.choices, isEmpty);

    expect(c.state.team, hasLength(1));
    final received = c.state.team.single;
    expect(received.speciesId, 'mrmime');
    expect(received.level, 17);
    expect(received.nickname, 'MARCEL');
    expect(received.name, 'MARCEL');
    expect(received.xp, Data.xpForLevel(17, received.growth));
    expect(c.state.dexOwned, contains('mrmime'));
    expect(c.state.flags, contains('event_traded_marcel'));

    c.interactNpc(_tradeNpc(trade));
    expect(c.dialog!.choices, isEmpty);
    expect(c.dialog!.pages.single, contains('Meu antigo'));
    expect(c.dialog!.pages.single, contains('MR.MIME'));
  });

  test('todas as 9 trocas funcionam com espécie, nível e apelidos corretos',
      () {
    final used = Data.trades.values.where((t) => t.textId != null);
    for (final trade in used) {
      final c = GameController();
      addTearDown(c.dispose);
      c.state.team.add(Creature.create(trade.giveSpecies, 13));

      c.interactNpc(NpcDef(
        id: 'npc_${trade.id}',
        x: 1,
        y: 1,
        properties: {'textId': trade.textId},
      ));
      expect(c.dialog!.pages.single, isNotEmpty, reason: trade.id);
      c.closeDialog(0);

      expect(c.state.flags, contains('event_traded_${trade.id}'),
          reason: trade.id);
      expect(c.state.team, hasLength(1), reason: trade.id);
      final received = c.state.team.single;
      expect(received.speciesId, trade.receiveSpecies, reason: trade.id);
      expect(received.level, 13, reason: trade.id);
      expect(received.nickname, trade.nickname, reason: trade.id);
      expect(c.dialog!.pages, hasLength(3), reason: trade.id);
      for (final page in c.dialog!.pages) {
        expect(page, isNotEmpty, reason: '${trade.id}: página vazia');
      }
    }
  });

  test('após a troca a fala de agradecimento muda por conjunto de diálogo', () {
    final c = GameController();
    addTearDown(c.dispose);
    final trade = _trade('lola');
    c.state.team.add(Creature.create('poliwhirl', 20));

    c.interactNpc(_tradeNpc(trade));
    c.closeDialog(0);
    expect(c.dialog!.pages.last, 'Valeu, cara!');

    c.interactNpc(_tradeNpc(trade));
    expect(c.dialog!.pages.single, contains('Como está meu'));
    expect(c.dialog!.pages.single, contains('POLIWHIRL'));
    expect(c.dialog!.pages.single, contains('JYNX'));
  });
}
