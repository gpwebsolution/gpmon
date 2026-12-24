/// Haptics leve centralizado.
///
/// A opção VIBRAÇÃO liga/desliga; testes podem trocar [backend] para contar
/// chamadas sem tocar no canal de plataforma.
library;

import 'package:flutter/services.dart';

// Controla a vibração leve do celular em um só lugar.
class Haptics {
  Haptics._();

  static bool enabled = true;
  static Future<void> Function() backend = HapticFeedback.lightImpact;

  // Faz a vibração leve, se estiver ligada e disponível.
  static Future<void> light() async {
    if (!enabled) return;
    try {
      await backend();
    } catch (_) {
      // Plataformas/testes sem canal de haptics simplesmente ignoram.
    }
  }

  static void reset() {
    enabled = true;
    backend = HapticFeedback.lightImpact;
  }
}
