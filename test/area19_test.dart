import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/script/scripts.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Data.load();
    await Maps.load();
    await Scripts.load();
  });

  test('rota 3 liga Cidade Brisa à Cidade Porto', () {
    expect(
      Maps.all.keys,
      containsAll(['route3', 'town3', 'store', 'house_porto']),
    );
    expect(Maps.get('town2').warpAt(0, 9)?.toMap, 'route3');
    expect(Maps.get('town2').warpAt(0, 10)?.toMap, 'route3');
    expect(Maps.get('route3').warpAt(19, 9)?.toMap, 'town2');
    expect(Maps.get('route3').warpAt(19, 10)?.toMap, 'town2');
    expect(Maps.get('route3').warpAt(0, 9)?.toMap, 'town3');
    expect(Maps.get('route3').warpAt(0, 10)?.toMap, 'town3');
    expect(Maps.get('town3').warpAt(21, 9)?.toMap, 'route3');
    expect(Maps.get('town3').warpAt(21, 10)?.toMap, 'route3');
  });

  test('interiores têm portas visíveis e warps simétricos', () {
    for (final (outside, door, inside) in [
      ('town3', (5, 5), 'store'),
      ('town3', (16, 5), 'house_porto'),
    ]) {
      final town = Maps.get(outside);
      final room = Maps.get(inside);
      expect(town.tileAt(door.$1, door.$2), 7, reason: outside);
      expect(room.tileAt(4, 5), 7, reason: inside);
      expect(town.warpAt(door.$1, door.$2)?.toMap, inside, reason: outside);
      expect(room.warpAt(4, 5)?.toMap, outside, reason: inside);
    }
  });

  test('conteúdo da Cidade Porto: treinador, loja e scripts', () {
    expect(Data.trainers.containsKey('tino'), isTrue);
    expect(Data.trainers['tino']!.sprite, 'trainer_class_sailor');
    expect(Data.shops.containsKey('porto'), isTrue);
    expect(Maps.get('route3').encounterId, 'route3');
    expect(Data.encounters['route3']!.slots, isNotEmpty);
    expect(Maps.get('route3').npcs.any((n) => n.trainerId == 'tino'), isTrue);
    for (final id in [
      'npc_tino',
      'npc_pescador',
      'npc_marinheiro',
      'sign_route3',
      'sign_town3',
    ]) {
      expect(Scripts.engine.get(id), isNotNull, reason: id);
    }
  });
}
