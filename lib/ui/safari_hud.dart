/// HUD do Jogo do Safari: passos restantes e esferas.
library;

import 'package:flutter/material.dart';
import '../game/controller.dart';
import '../game/data.dart';
import 'gb.dart';

class SafariHudOverlay extends StatelessWidget {
  final GameController ctrl;

  const SafariHudOverlay({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        if (!ctrl.safariHudVisible) return const SizedBox.shrink();
        final steps = ctrl.state.safariSteps.toString().padLeft(3, '0');
        final balls = ctrl.state.safariBalls.toString().padLeft(2, '0');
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
                      Text('$steps/500', style: Gb.text(size: 7)),
                      Text(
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
