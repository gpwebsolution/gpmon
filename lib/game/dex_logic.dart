/// Regras do GPDex: quais espécies foram vistas/capturadas e em que ordem.
library;

import 'data.dart';
import 'models.dart';

enum DexStatus { unknown, seen, caught }

class DexEntry {
  final int number;
  final Species species;
  final DexStatus status;
  const DexEntry(this.number, this.species, this.status);

  bool get caught => status == DexStatus.caught;
  bool get seen => status != DexStatus.unknown;
  String get label => number.toString().padLeft(3, '0');
}

/// Monta a lista completa do GPDex em ordem estável (id da espécie).
List<DexEntry> buildDex(GameState state) {
  final species = Data.species.values.toList()
    ..sort((a, b) => a.id.compareTo(b.id));
  return [
    for (var i = 0; i < species.length; i++)
      DexEntry(
        i + 1,
        species[i],
        state.dexCaught.contains(species[i].id)
            ? DexStatus.caught
            : state.dexSeen.contains(species[i].id)
                ? DexStatus.seen
                : DexStatus.unknown,
      ),
  ];
}

int dexSeenCount(GameState state) =>
    buildDex(state).where((e) => e.seen).length;

int dexCaughtCount(GameState state) =>
    buildDex(state).where((e) => e.caught).length;
