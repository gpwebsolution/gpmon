/// Resolução da pesca fiel ao Pokémon Red (`engine/items/item_effects.asm`).
///
/// O motor original sorteia um byte (0..255) e testa o bit menos significativo:
/// bit 1 = "nem uma mordida"; bit 0 = escolhe o índice com os 2 bits seguintes
/// (`(valor >> 1) & 3`) e, se o índice passar do tamanho da tabela/grupo,
/// sorteia de novo. Por isso a chance efetiva no Good Rod é 1/3 de fisgada
/// (1/6 para cada espécie) e no Super Rod é `B/(4+B)` para um grupo de `B`
/// espécies (`1/(4+B)` cada), com `4/(4+B)` de "nem uma mordida".
library;

import 'dart:math';
import '../data/models.dart';

// Resultados possíveis de uma tentativa de pesca.
enum FishingOutcomeKind { bite, noNibble, nothingHere }

// Guarda espécie e nível quando há fisgada.
class FishingOutcome {
  final FishingOutcomeKind kind;
  final String? species;
  final int? level;

  const FishingOutcome(this.kind, {this.species, this.level});
  const FishingOutcome.noNibble() : this(FishingOutcomeKind.noNibble);
  const FishingOutcome.nothingHere() : this(FishingOutcomeKind.nothingHere);
}

// Implementa as regras de sorteio das três varas.
class Fishing {
  const Fishing._();

  /// Old Rod: Magikarp nível 5, sempre que há água à frente.
  /// Good Rod: Goldeen/Poliwag nível 10.
  /// Super Rod: grupo do mapa (ou "nada aqui" sem grupo cadastrado).
  static FishingOutcome roll(
    FishingRodDef rod, {
    required String mapId,
    required Random rng,
  }) {
    // Cada vara tem regra própria de sorteio.
    switch (rod.id) {
      case 'old_rod':
        final slot = rod.slots.first;
        return FishingOutcome(
          FishingOutcomeKind.bite,
          species: slot.species,
          level: slot.level,
        );
      case 'good_rod':
        while (true) {
          final value = rng.nextInt(256);
          if ((value & 1) == 1) return const FishingOutcome.noNibble();
          final index = (value >> 1) & 3;
          if (index >= rod.slots.length) continue;
          final slot = rod.slots[index];
          return FishingOutcome(
            FishingOutcomeKind.bite,
            species: slot.species,
            level: slot.level,
          );
        }
      case 'super_rod':
        // Super Rod consulta o grupo configurado para o mapa.
        final groupNumber = rod.mapGroups[mapId];
        final group = groupNumber == null ? null : rod.groups[groupNumber];
        if (group == null || group.isEmpty) {
          return const FishingOutcome.nothingHere();
        }
        while (true) {
          final value = rng.nextInt(256);
          if ((value & 1) == 1) return const FishingOutcome.noNibble();
          final index = (value >> 1) & 3;
          if (index >= group.length) continue;
          final slot = group[index];
          return FishingOutcome(
            FishingOutcomeKind.bite,
            species: slot.species,
            level: slot.level,
          );
        }
      default:
        return const FishingOutcome.nothingHere();
    }
  }
}
