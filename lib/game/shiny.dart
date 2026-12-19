/// Variante shiny opt-in: 1 em 512, desligada por padrão.
library;

import 'dart:math';

const int shinyOdds = 512;

bool rollShiny(Random rng, {required bool enabled}) =>
    enabled && rng.nextInt(shinyOdds) == 0;
