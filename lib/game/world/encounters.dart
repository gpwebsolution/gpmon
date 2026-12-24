/// Métodos de encontro selvagem e os pesos dos slots Gen 1.
library;

import 'map_models.dart';

// Métodos de encontro disponíveis nos mapas.
enum EncounterMethod { grass, cave, surf, fishing }

/// Pesos de `probabilities.asm` (Gen 1): 51/51/39/25/25/25/13/13/11/3 (soma
/// 256). O nome histórico é mantido para não quebrar imports existentes.
const List<int> fireRedSlotWeights = <int>[
  51,
  51,
  39,
  25,
  25,
  25,
  13,
  13,
  11,
  3,
];

/// Método de encontro disparado pelo tile pisado, ou `null` se não houver.
// Prioriza grama, depois água, depois caverna.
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
// Usa tabela específica do método com fallback.
String? encounterTableIdFor(MapDef map, EncounterMethod method) =>
    switch (method) {
      EncounterMethod.grass => map.encounterId,
      EncounterMethod.cave => map.caveEncounterId ?? map.encounterId,
      EncounterMethod.surf => map.surfEncounterId ?? map.encounterId,
      EncounterMethod.fishing =>
        map.fishingEncounterId ?? map.surfEncounterId ?? map.encounterId,
    };
