/// HUD do Jogo do Safari: passos restantes e esferas.
library;

import 'package:flutter/material.dart';
import '../game/controller.dart';
import '../game/data.dart';
import 'gb.dart';
import 'fx/red_font.dart';

class SafariHudOverlay extends StatelessWidget {
  final GameController ctrl;

  const SafariHudOverlay({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    // Monta o HUD com passos e esferas restantes.
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        if (!ctrl.safariHudVisible) return const SizedBox.shrink();
        // Formata os números com três e dois dígitos.
        final steps = ctrl.state.safariSteps.toString().padLeft(3, '0');
        final balls = ctrl.state.safariBalls.toString().padLeft(2, '0');
        // O HUD não intercepta os toques do jogo.
        return IgnorePointer(
          child: GbScaled(
            child: Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: GbBox(
                  padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RedText('$steps/500', style: Gb.text(size: 7)),
                      RedText(
                        Data.format(
                          'battle_safari_ball',
                          {'count': balls},
                          'BALL×{count}',
                        ),
                        style: Gb.text(size: 7),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
