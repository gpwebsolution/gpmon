import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/game/world/tiles.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Maps.load();
  });

  test('tileset tem pisos de bioma, transições e sombra', () {
    expect(tilesetTileCount, pathEdgeLastTile + 1);
    expect(pathEdgeLastTile - pathEdgeFirstTile + 1, 16);
    expect(isPathEdgeTile(pathEdgeFirstTile), isTrue);
    expect(isPathEdgeTile(pathEdgeLastTile), isTrue);
    expect(isPathEdgeTile(pathEdgeFirstTile - 1), isFalse);
    expect(isPathEdgeTile(pathEdgeLastTile + 1), isFalse);
    for (final map in Maps.all.values) {
      expect(map.tileCount, tilesetTileCount, reason: map.id);
    }
  });

  test('mapas usam os novos pisos', () {
    final town3 = Maps.get('town3');
    final route3 = Maps.get('route3');
    final cave = Maps.get('cave1');
    final deep = Maps.get('cave1_deep');
    final home = Maps.get('home');

    expect(town3.tileAt(14, 11), sandTile);
    expect(town3.tileAt(14, 16), shoreTile);
    expect(route3.tileAt(7, 5), sandTile);
    expect(route3.tileAt(8, 5), shoreTile);

    expect(cave.tileAt(1, 1), caveFloorTile);
    expect(cave.tileAt(0, 0), caveWallTile);
    expect(cave.isSolid(0, 0), isTrue);
    expect(deep.tileAt(1, 1), caveFloorTile);
    expect(deep.tileAt(0, 0), caveWallTile);

    expect(home.tileAt(1, 2), woodFloorTile);
  });

  test('caminhos usam variante de borda conforme os vizinhos', () {
    final village = Maps.get('village');
    expect(isPathEdgeTile(village.tileAt(9, 1)), isTrue);
    expect(village.tileAt(9, 1), pathEdgeFirstTile + 4);
    expect(village.tileAt(9, 2), pathEdgeFirstTile + 4);
    expect(isPathEdgeTile(village.tileAt(9, 6)), isTrue);
  });

  test('objetos projetam sombra no piso abaixo', () {
    final village = Maps.get('village');
    final shadow = village.shadowAt(3, 5);
    expect(shadow, shadowTile);
    var shadows = 0;
    for (var y = 0; y < village.height; y++) {
      for (var x = 0; x < village.width; x++) {
        if (village.shadowAt(x, y) == shadowTile) shadows++;
      }
    }
    expect(shadows, greaterThan(5));
  });
}
