import 'package:flutter/material.dart';
import '../gb.dart';

/// Separa o frame lógico 160×144 do viewport real da batalha.
///
/// No modo [immersive] a cena 160×144 é escalada por [FittedBox] (com pixels
/// nítidos) e o fundo `battle_bg` cobre toda a área restante em retrato e
/// paisagem, eliminando a moldura preta. Fora do modo imersivo o comportamento
/// é idêntico ao antigo [GbScaled].
const Map<String, String> _battleBgAssets = {
  'grass': 'assets/images/battle_bg_grass.png',
  'water': 'assets/images/battle_bg_water.png',
  'cave': 'assets/images/battle_bg_cave.png',
  'gym': 'assets/images/battle_bg_gym.png',
};

/// Caminho do fundo de batalha para um contexto (`grass`, `water`, `cave`,
/// `gym`), com fallback para grama.
String battleBgAsset(String key) =>
    _battleBgAssets[key] ?? _battleBgAssets['grass']!;

class BattleViewport extends StatelessWidget {
  final Widget child;
  final bool immersive;
  final String background;

  const BattleViewport({
    super.key,
    required this.child,
    this.immersive = true,
    this.background = 'grass',
  });

  @override
  Widget build(BuildContext context) {
    if (!immersive) return GbScaled(child: child);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF071120),
            image: DecorationImage(
              image: AssetImage(battleBgAsset(background)),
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
