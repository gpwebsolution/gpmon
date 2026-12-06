/// Abstração de plataforma para manter lib/game livre de dart:io.
library;

import 'dart:io' show Platform;

abstract class PlatformInfo {
  bool get isMobile;
}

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

class FakePlatformInfo implements PlatformInfo {
  @override
  final bool isMobile;
  const FakePlatformInfo({this.isMobile = false});
}
