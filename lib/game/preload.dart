/// Pré-carregamento de imagens feito durante a splash.
///
/// Regra de ouro (P0-T5): a splash aquece **apenas** uma lista explícita de
/// imagens de UI. Nada de varrer o `AssetManifest` e decodificar o bundle
/// inteiro — sprites de Pokémon/treinadores são carregados sob demanda com
/// cache LRU na batalha. O atlas FX é decodificado por [FxAtlas.load].
library;

import 'dart:async';

import 'package:flame/flame.dart';
import 'package:flutter/widgets.dart';

import 'data.dart';
import 'item_icons.dart';

class GamePreloader {
  static const worldSprites = [
    'tiles.png',
    'chars/player.png',
    'chars/player_f.png',
    'chars/rival.png',
    'chars/villager.png',
    'chars/nurse.png',
    'chars/prof.png',
    'chars/trainer.png',
    'chars/boulder.png',
  ];

  /// Lista explícita de imagens de UI aquecidas no boot.
  ///
  /// Sprites de criaturas, treinadores, mapas de Kanto e afins NÃO entram aqui.
  static const uiImages = <String>[
    'battle_bg.png',
    'battle_bg_cave.png',
    'battle_bg_cave_tall.png',
    'battle_bg_grass.png',
    'battle_bg_grass_tall.png',
    'battle_bg_gym.png',
    'battle_bg_gym_tall.png',
    'battle_bg_water.png',
    'battle_bg_water_tall.png',
    'battle_platform_cave.png',
    'battle_platform_grass.png',
    'battle_platform_gym.png',
    'battle_platform_water.png',
    'logo.png',
    'pokeball.png',
    'potion.png',
    'tiles.png',
    'title_bg.png',
    'vs_bg_champion.png',
    'vs_bg_default.png',
    'vs_bg_elite.png',
    'vs_bg_leader.png',
    'vs_bg_rival.png',
  ];

  static final Set<String> _uiImagePaths = {
    for (final name in uiImages) 'assets/images/$name',
    for (var i = 0; i < 8; i++) 'assets/images/badges/badge_$i.png',
  };

  static const _batchSize = 16;

  /// `true` somente para os assets de UI explicitamente aquecidos no boot.
  static bool isPreloadAllowlisted(String asset) =>
      _uiImagePaths.contains(asset);

  static Future<void> preload(BuildContext context) async {
    await Future.wait([
      _precacheFlutterImages(context),
      _precacheWorldImages(),
    ]);
  }

  static Future<void> _precacheFlutterImages(BuildContext context) {
    final config = createLocalImageConfiguration(context);
    return _precacheWithConfig(config);
  }

  static Future<void> _precacheWithConfig(ImageConfiguration config) async {
    final assets = _uiImagePaths.toList();
    for (var i = 0; i < assets.length; i += _batchSize) {
      final end = (i + _batchSize).clamp(0, assets.length);
      await Future.wait([
        for (final asset in assets.sublist(i, end))
          _precacheImage(AssetImage(asset), config),
      ]);
    }
  }

  static Future<void> _precacheImage(
    ImageProvider provider,
    ImageConfiguration config,
  ) {
    final completer = Completer<void>();
    final stream = provider.resolve(config);
    ImageStreamListener? listener;
    listener = ImageStreamListener(
      (_, __) {
        if (listener != null) stream.removeListener(listener);
        if (!completer.isCompleted) completer.complete();
      },
      onError: (_, __) {
        if (listener != null) stream.removeListener(listener);
        if (!completer.isCompleted) completer.complete();
      },
    );
    stream.addListener(listener);
    return completer.future;
  }

  static Future<void> _precacheWorldImages() async {
    await Flame.images.loadAll(worldSprites);
    // Ids da Gen 1 sem arte própria caem no ícone genérico, sem abortar o boot.
    final available = await ItemIcons.available();
    await Flame.images.load(ItemIcons.fallback);
    for (final item in Data.items.values) {
      await Flame.images.load(ItemIcons.resolve(available, item.iconFile));
    }
  }
}
