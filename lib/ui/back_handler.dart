/// Intercepta o botão Voltar do sistema (Android) e delega ao jogo.
library;

import 'package:flutter/material.dart';

/// Impede que o Voltar feche o app e encaminha a ação para [onBack].
///
/// O jogo trata o Voltar como o botão B: no mundo abre a pausa, em menus volta
/// um nível e no título pede confirmação para sair.
class BackHandler extends StatelessWidget {
  final VoidCallback onBack;
  final Widget child;

  const BackHandler({super.key, required this.onBack, required this.child});

  @override
  Widget build(BuildContext context) {
    // Bloqueia o fechamento nativo e chama o jogo.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // Só repassa o Voltar quando o app não fechou.
        onBack();
      },
      child: child,
    );
  }
}
