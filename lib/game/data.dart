/// Fachada de acesso aos dados do jogo.
///
/// O conteúdo real vive em assets/data/*.json e é carregado uma única vez por
/// [Data.load] antes de runApp (e nos testes). Nenhum conteúdo de jogo fica
/// hardcoded neste arquivo.
library;

import 'package:flutter/services.dart' show AssetBundle;
import 'data/loader.dart';
import 'data/models.dart';

export 'data/models.dart';

class Data {
  Data._();

  static GameData? _data;

  static bool get isLoaded => _data != null;

  /// Idioma ativo da interface: `pt` (padrão) ou `en`.
  static String language = 'pt';

  static GameData get _g {
    final d = _data;
    if (d == null) {
      throw StateError(
        'Data ainda não foi carregado. Chame await Data.load() antes de usar o jogo.',
      );
    }
    return d;
  }

  static Future<void> load({AssetBundle? bundle}) async {
    _data = await GameDataLoader(bundle: bundle).load();
  }

  /// Usado por testes que montam um GameData em memória.
  static void setForTests(GameData data) => _data = data;

  static Map<String, Move> get moves => _g.moves;
  static Map<String, Species> get species => _g.species;
  static Map<String, Ability> get abilities => _g.abilities;
  static Map<String, Item> get items => _g.items;
  static Map<String, TrainerDef> get trainers => _g.trainers;
  static Map<String, EncounterTable> get encounters => _g.encounters;
  static Map<String, ShopDef> get shops => _g.shops;
  static Map<String, TmDef> get tms => _g.tms;
  static Map<String, String> get strings => _g.strings;
  static List<String> get starters => _g.starters;
  static Move get struggle => _g.struggle;
  static TypeChart get typeChart => _g.typeChart;

  static String string(String key, [String fallback = '']) {
    final g = _data;
    if (g == null) return fallback;
    if (language == 'en') {
      return g.stringsEn[key] ?? g.strings[key] ?? fallback;
    }
    return g.strings[key] ?? fallback;
  }

  /// Substitui `{nome}` em uma string localizada.
  static String format(
    String key,
    Map<String, String> args, [
    String fallback = '',
  ]) {
    var text = string(key, fallback);
    for (final entry in args.entries) {
      text = text.replaceAll('{${entry.key}}', entry.value);
    }
    return text;
  }

  /// Curva de experiência: experiência total necessária para o nível.
  static int xpForLevel(int level, [Growth growth = Growth.medium]) {
    final n = level * level * level;
    return switch (growth) {
      Growth.fast => (n * 4) ~/ 5,
      Growth.medium => n,
      Growth.slow => (n * 5) ~/ 4,
    };
  }

  /// Espécie que o rival escolhe: a que perde para o inicial do jogador.
  static String rivalPickFor(String starter) {
    final sp = species[starter];
    if (sp == null) return starters.isEmpty ? '' : starters.first;
    for (final candidate in starters) {
      if (candidate == starter) continue;
      final c = species[candidate];
      if (c == null) continue;
      if (typeMultiplier(c.type, sp.type) > 1.0) return candidate;
    }
    return starters.firstWhere((id) => id != starter, orElse: () => starter);
  }
}

/// Multiplicador de tipo (0, 0.5, 1 ou 2 na Geração 1).
double typeMultiplier(ElementType attack, ElementType defense) =>
    Data.typeChart.multiplier(attack, defense);

/// Multiplicador combinando os dois tipos do defensor (Gen 1 aplica em sequência).
double typeMultiplierAgainst(
    ElementType attack, List<ElementType> defenseTypes) {
  var result = 1.0;
  for (final t in defenseTypes) {
    result *= typeMultiplier(attack, t);
  }
  return result;
}
