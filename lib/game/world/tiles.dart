/// Índices fixos do tileset (`assets/images/tiles.png`).
///
/// A fonte de verdade é `tools/tileset.py`; estes valores existem para o jogo e
/// os testes não dependerem de números soltos.
library;

const int sandTile = 17;
const int caveFloorTile = 18;
const int caveWallTile = 19;
const int woodFloorTile = 20;
const int shoreTile = 21;
const int shadowTile = 22;
const int pathEdgeFirstTile = 23;
const int pathEdgeLastTile = 38;

/// Quantidade total de tiles no atlas; os mapas validam contra este limite.
const int tilesetTileCount = 39;

bool isPathEdgeTile(int tile) =>
    tile >= pathEdgeFirstTile && tile <= pathEdgeLastTile;
