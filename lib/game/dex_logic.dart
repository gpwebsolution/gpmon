/// Regras do GPDex: quais espécies foram vistas/capturadas e em que ordem.
library;

import 'data.dart';
import 'models.dart';

// Estados de uma espécie no GPDex: desconhecida, vista ou capturada.
enum DexStatus { unknown, seen, caught }

// Representa uma linha do GPDex com número, espécie e estado.
class DexEntry {
  final int number;
  final Species species;
  final DexStatus status;
  const DexEntry(this.number, this.species, this.status);

  bool get caught => status == DexStatus.caught;
  bool get seen => status != DexStatus.unknown;
  String get label => number.toString().padLeft(3, '0');
}

// Espécies sem número nacional ficam no fim da lista.
int _dexOrder(Species s) => s.dex > 0 ? s.dex : 1 << 20;

/// Monta a lista completa do GPDex na ordem da Pokédex nacional.
///
/// Na fonte Gen 1 usa `Species.dex` (1..151); no conteúdo v1, sem número
/// nacional, mantém a ordem estável pelo id para os testes legados.
List<DexEntry> buildDex(GameState state) {
  final species = Data.species.values.toList()
    ..sort((a, b) {
      final order = _dexOrder(a).compareTo(_dexOrder(b));
      return order != 0 ? order : a.id.compareTo(b.id);
    });
  return [
    for (var i = 0; i < species.length; i++)
      DexEntry(
        species[i].dex > 0 ? species[i].dex : i + 1,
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
