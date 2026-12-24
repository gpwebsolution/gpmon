/// Descoberta dos ícones de item realmente presentes no bundle.
///
/// A fonte Gen 1 usa ids do Red (`poke_ball`, `tm21`…) que ainda não têm arte.
/// Em vez de tentar carregar um caminho inexistente (o cache do Flame reporta
/// esse erro mesmo quando capturado), consultamos o manifesto uma vez e caímos
/// num ícone genérico.
library;

import 'package:flutter/services.dart'
    show AssetBundle, AssetManifest, rootBundle;

// Descobre quais ícones existem e substitui os ausentes.
class ItemIcons {
  ItemIcons._();

  static const _prefix = 'assets/images/';
  // Ícone genérico usado quando a arte do item não existe.
  static const fallback = 'items/potion.png';

  static Set<String>? _available;

  /// Caminhos relativos a `assets/images/` existentes no bundle.
  static Future<Set<String>> available({AssetBundle? bundle}) async {
    final cached = _available;
    if (cached != null) return cached;
    final manifest =
        await AssetManifest.loadFromAssetBundle(bundle ?? rootBundle);
    final paths = <String>{
      for (final path in manifest.listAssets())
        if (path.startsWith(_prefix)) path.substring(_prefix.length),
    };
    return _available = paths;
  }

  /// Ícone a carregar para [file], caindo no genérico se não existir.
  static String resolve(Set<String> available, String file) =>
      available.contains(file) ? file : fallback;
}
