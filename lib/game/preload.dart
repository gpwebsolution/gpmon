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

// Prepara imagens e ícones antes do jogo começar.
class GamePreloader {
  static const worldSprites = [
    'tiles.png',
    'chars/gen1/red.png',
    'chars/gen1/girl.png',
    'chars/gen1/blue.png',
    'chars/gen1/oak.png',
    'chars/gen1/nurse.png',
    'chars/gen1/boulder.png',
  ];

  /// Lista explícita de imagens de UI aquecidas no boot.
  ///
  /// Sprites de criaturas, treinadores, mapas de Kanto e afins NÃO entram aqui.
  static const uiImages = <String>[
    'battle_bg_classic.png',
    'battle_bg_classic_tall.png',
    'battle_platform_classic.png',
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

  // Inicia os dois grupos de imagens ao mesmo tempo.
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

  // Divide a lista em lotes para não travar o boot.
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

  // Espera a imagem carregar mesmo se der erro.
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
