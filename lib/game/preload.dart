/// Pré-carregamento de imagens feito durante a splash.
///
/// As imagens do atlas FX já são decodificadas por [FxAtlas.load] no boot, por
/// isso ficam de fora do cache de imagens do Flutter. O restante é aquecido em
/// lotes para não concorrer demais pela decodificação.
library;

import 'dart:async';

import 'package:flame/flame.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter/widgets.dart';

import 'data.dart';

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
  ];

  static const _batchSize = 16;

  static Future<void> preload(BuildContext context) async {
    await Future.wait([
      _precacheFlutterImages(context),
      _precacheWorldImages(),
    ]);
  }

  static bool _isUiImage(String asset) {
    if (!asset.startsWith('assets/images/')) return false;
    if (asset.startsWith('assets/images/fx/')) return false;
    return asset.endsWith('.png') ||
        asset.endsWith('.webp') ||
        asset.endsWith('.jpg') ||
        asset.endsWith('.jpeg');
  }

  static Future<void> _precacheFlutterImages(BuildContext context) {
    final config = createLocalImageConfiguration(context);
    return _precacheWithConfig(config);
  }

  static Future<void> _precacheWithConfig(ImageConfiguration config) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().where(_isUiImage).toList();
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
    await Future.wait([
      for (final id in Data.items.keys) Flame.images.load('items/$id.png'),
    ]);
  }
}
