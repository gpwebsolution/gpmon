/// Fachada de acesso aos dados do jogo.
///
/// O conteúdo real vive em assets/data/*.json e é carregado uma única vez por
/// [Data.load] antes de runApp (e nos testes). Nenhum conteúdo de jogo fica
/// hardcoded neste arquivo.
library;

import 'package:flutter/services.dart' show AssetBundle;
import '../core/exp_gen1.dart' as exp;
import 'data/gen1_loader.dart';
import 'data/loader.dart';
import 'data/models.dart';

export 'data/models.dart';

class Data {
  Data._();

  static GameData? _data;
  static bool _isGen1 = false;

  static bool get isLoaded => _data != null;

  /// `true` quando a fonte ativa é `assets/data/gen1/` (Pokémon Red).
  static bool get isGen1 => _isGen1;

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

  static Future<void> load({AssetBundle? bundle, bool gen1 = false}) async {
    _data = gen1
        ? await Gen1DataLoader(bundle: bundle).load()
        : await GameDataLoader(bundle: bundle).load();
    _isGen1 = gen1;
  }

  /// Carrega o runtime a partir de `assets/data/gen1/` (dados reais do Red).
  ///
  /// Ainda depende da migração dos mapas/scripts, que hoje referenciam os ids
  /// da v1; por isso o padrão de [load] continua no carregador antigo.
  static Future<void> loadGen1({AssetBundle? bundle}) =>
      load(bundle: bundle, gen1: true);

  /// Usado por testes que montam um GameData em memória.
  static void setForTests(GameData data) => _data = data;

  static Map<String, Move> get moves => _g.moves;
  static Map<String, Species> get species => _g.species;
  static Map<String, Item> get items => _g.items;
  static Map<String, TrainerDef> get trainers => _g.trainers;
  static Map<String, EncounterTable> get encounters => _g.encounters;
  static Map<String, ShopDef> get shops => _g.shops;
  static Map<String, TmDef> get tms => _g.tms;
  static Map<String, TradeDef> get trades => _g.trades;
  static Map<String, PrizeVendorDef> get prizes => _g.prizes;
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

  /// Trocas dentro do jogo oferecidas por um NPC (`textId` do mapa).
  static TradeDef? tradeForTextId(String? textId) {
    if (textId == null || textId.isEmpty) return null;
    for (final trade in _g.trades.values) {
      if (trade.textId == textId) return trade;
    }
    return null;
  }

  /// Banca de prêmios do Cassino ligada ao `textId` da placa/balcão.
  static PrizeVendorDef? prizeVendorForTextId(String? textId) {
    if (textId == null || textId.isEmpty) return null;
    for (final vendor in _g.prizes.values) {
      if (vendor.textId == textId) return vendor;
    }
    return null;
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
  ///
  /// Delega para [exp.ExpGen1], que tem as 6 curvas do Red.
  static int xpForLevel(int level, [Growth growth = Growth.medium]) {
    final rate = switch (growth) {
      Growth.fast => exp.GrowthRate.fast,
      Growth.medium => exp.GrowthRate.mediumFast,
      Growth.slow => exp.GrowthRate.slow,
      Growth.mediumSlow => exp.GrowthRate.mediumSlow,
      Growth.slightlyFast => exp.GrowthRate.slightlyFast,
      Growth.slightlySlow => exp.GrowthRate.slightlySlow,
    };
    return exp.ExpGen1.expForLevel(rate, level);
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
