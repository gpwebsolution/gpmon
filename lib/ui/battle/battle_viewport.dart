import 'package:flutter/material.dart';
import '../gb.dart';

/// Separa o frame lógico 160×144 do viewport real da batalha.
///
/// No modo [immersive] a cena 160×144 é escalada por [FittedBox] (com pixels
/// nítidos) e o fundo `battle_bg` cobre toda a área restante em retrato e
/// paisagem, eliminando a moldura preta. Fora do modo imersivo o comportamento
/// é idêntico ao antigo [GbScaled].
class BattleViewport extends StatelessWidget {
  final Widget child;
  final bool immersive;

  const BattleViewport({
    super.key,
    required this.child,
    this.immersive = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!immersive) return GbScaled(child: child);
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFF071120),
            image: DecorationImage(
              image: AssetImage('assets/images/battle_bg.png'),
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
            ),
          ),
        ),
        Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: Gb.screenW,
              height: Gb.screenH,
              child: DefaultTextStyle(style: Gb.text(), child: child),
            ),
          ),
        ),
      ],
    );
  }
}
