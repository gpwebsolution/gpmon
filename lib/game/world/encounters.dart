/// Métodos de encontro selvagem e o layout de 12 slots FireRed-like.
library;

import 'map_models.dart';

enum EncounterMethod { grass, cave, surf, fishing }

/// Pesos dos 12 slots de terreno (grama/caverna) no estilo FireRed:
/// 20/20/10/10/10/10/5/5/4/4/1/1 (soma 100).
const List<int> fireRedSlotWeights = <int>[
  20,
  20,
  10,
  10,
  10,
  10,
  5,
  5,
  4,
  4,
  1,
  1,
];

/// Método de encontro disparado pelo tile pisado, ou `null` se não houver.
EncounterMethod? encounterMethodFor({
  required bool tallGrass,
  required bool water,
  required bool surfUnlocked,
  required bool cave,
}) {
  if (tallGrass) return EncounterMethod.grass;
  if (water && surfUnlocked) return EncounterMethod.surf;
  if (cave) return EncounterMethod.cave;
  return null;
}

/// Tabela configurada no mapa para o método, com fallback para a tabela
/// principal (compatível com mapas antigos que só têm `encounterId`).
String? encounterTableIdFor(MapDef map, EncounterMethod method) =>
    switch (method) {
      EncounterMethod.grass => map.encounterId,
      EncounterMethod.cave => map.caveEncounterId ?? map.encounterId,
      EncounterMethod.surf => map.surfEncounterId ?? map.encounterId,
      EncounterMethod.fishing =>
        map.fishingEncounterId ?? map.surfEncounterId ?? map.encounterId,
    };
