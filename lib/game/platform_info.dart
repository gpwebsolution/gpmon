/// Abstração de plataforma para manter lib/game livre de dart:io.
library;

import 'dart:io' show Platform;

// Define se o app roda em celular ou desktop.
abstract class PlatformInfo {
  bool get isMobile;
}

// Implementação real usando a plataforma do sistema.
class IoPlatformInfo implements PlatformInfo {
  const IoPlatformInfo();

  @override
  bool get isMobile {
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }
}
