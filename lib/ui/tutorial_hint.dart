/// Banner não bloqueante de dica contextual no mundo.
library;

import 'package:flutter/material.dart';
import '../game/controller.dart';
import '../game/data.dart';
import 'gb.dart';

class TutorialHintOverlay extends StatelessWidget {
  final GameController ctrl;

  const TutorialHintOverlay({super.key, required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final text = ctrl.hint;
        if (text == null || ctrl.modal) return const SizedBox.shrink();
        return IgnorePointer(
          child: GbScaled(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(5, 0, 5, 5),
                child: GbBox(
                  padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Data.string('hint_label', 'DICA'),
                        style: Gb.text(size: 6.5),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(text, style: Gb.text(size: 7)),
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
