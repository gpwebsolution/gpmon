import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/core/type_chart.dart';

void main() {
  test('fatores conferem com data/types/type_matchups.asm', () {
    expect(TypeChart.factorOf(PokemonType.water, PokemonType.fire), 20);
    expect(TypeChart.factorOf(PokemonType.fire, PokemonType.grass), 20);
    expect(TypeChart.factorOf(PokemonType.water, PokemonType.water), 5);
    expect(TypeChart.factorOf(PokemonType.normal, PokemonType.ghost), 0);
    expect(TypeChart.factorOf(PokemonType.ghost, PokemonType.psychic), 0);
    expect(TypeChart.factorOf(PokemonType.psychic, PokemonType.psychic), 5);
    expect(TypeChart.factorOf(PokemonType.ice, PokemonType.dragon), 20);
    expect(TypeChart.factorOf(PokemonType.fire, PokemonType.dragon), 5);
    expect(TypeChart.factorOf(PokemonType.normal, PokemonType.normal), 10);
  });

  test('tabela tem as 82 entradas explícitas do pokered', () {
    expect(typeEffects.length, 82);
  });

  test('físico/especial é por tipo (Gen 1)', () {
    expect(TypeChart.isPhysical(PokemonType.normal), isTrue);
    expect(TypeChart.isPhysical(PokemonType.ghost), isTrue);
    expect(TypeChart.isPhysical(PokemonType.fighting), isTrue);
    expect(TypeChart.isPhysical(PokemonType.fire), isFalse);
    expect(TypeChart.isSpecial(PokemonType.fire), isTrue);
    expect(TypeChart.isSpecial(PokemonType.psychic), isTrue);
    expect(TypeChart.isSpecial(PokemonType.dragon), isTrue);
    expect(TypeChart.isPhysical(PokemonType.water), isFalse);
  });

  test('aplica efetividade em tipos duplos truncando por passo', () {
    // Gelo × (Grama/Veneno): 20/10 e neutro → dobra.
    expect(
      TypeChart.applyToDamage(
        100,
        PokemonType.ice,
        [PokemonType.grass, PokemonType.poison],
      ),
      200,
    );
    // Gelo × (Terra/Voador): 20/10 e 20/10 → quadruplica.
    expect(
      TypeChart.applyToDamage(
        100,
        PokemonType.ice,
        [PokemonType.ground, PokemonType.flying],
      ),
      400,
    );
    // Normal × Fantasma: imune.
    expect(
      TypeChart.applyToDamage(
        100,
        PokemonType.normal,
        [PokemonType.ghost],
      ),
      0,
    );
  });
}
