import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world/render_cache.dart';
import 'package:gpmon/game/world/weather.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final map = MapDef(
    id: 'cache_test',
    name: 'Cache',
    width: 4,
    height: 3,
    tileCount: 40,
    ground: const [
      3, 3, 0, 0, //
      3, 0, 0, 1, //
      0, 0, 0, 0, //
    ],
    collision: List<int>.filled(12, 0),
    above: List<int>.filled(12, -1),
    signs: const {'1,2': 'placa'},
    signScripts: const {'2,1': 'script_placa'},
    triggers: const [
      TriggerDef(x: 1, y: 1, script: 'placa', width: 2, visual: 'plate'),
    ],
    properties: const {'weather': 'rain'},
  );

  test('retângulos de origem e destino são reutilizados', () {
    final cache = MapRenderCache.build(map);
    expect(identical(cache.source(0), cache.source(0)), isTrue);
    expect(identical(cache.source(3), cache.source(3)), isTrue);
    expect(cache.source(3).left, 48);
    expect(cache.source(0).width, 16);

    expect(identical(cache.destination(2, 1), cache.destination(2, 1)), isTrue);
    expect(cache.destination(2, 1).left, 32);
    expect(cache.destination(2, 1).top, 16);
    expect(cache.destination(-1, 0), cache.source(0));
    expect(cache.destination(0, 99), cache.source(0));
  });

  test('costa, placas, sinais e clima são pré-computados', () {
    final cache = MapRenderCache.build(map);

    expect(cache.isCoast(1, 0), isTrue);
    expect(cache.isCoast(0, 1), isTrue);
    expect(cache.isCoast(0, 0), isTrue);
    expect(cache.isCoast(2, 0), isFalse);
    expect(cache.coastMask(0, 0), 8);
    expect(cache.coastMask(1, 0), 28);
    expect(cache.coastMask(1, 1), 0);

    expect(cache.signTiles, containsAll([(1, 2), (2, 1)]));
    expect(cache.plateTriggers, hasLength(1));
    expect(cache.weather, WeatherKind.rain);
    expect(cache.tileSources.length, greaterThanOrEqualTo(40));
  });

  test('todos os mapas reais geram cache consistente', () async {
    await Maps.load();
    expect(Maps.all, isNotEmpty);

    for (final m in Maps.all.values) {
      final cache = MapRenderCache.build(m);
      expect(cache.tileDestinations.length, m.width * m.height, reason: m.id);
      expect(cache.waterCoast.length, m.width * m.height, reason: m.id);
      expect(cache.coastMasks.length, m.width * m.height, reason: m.id);
      expect(cache.tileSources.length, greaterThanOrEqualTo(1), reason: m.id);

      final last = cache.destination(m.width - 1, m.height - 1);
      expect(last.right, m.width * 16.0, reason: m.id);
      expect(last.bottom, m.height * 16.0, reason: m.id);

      for (final (x, y) in cache.signTiles) {
        expect(x, inInclusiveRange(0, m.width - 1), reason: m.id);
        expect(y, inInclusiveRange(0, m.height - 1), reason: m.id);
      }
    }
  });
}
