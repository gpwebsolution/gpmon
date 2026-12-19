/// Animação nativa de troca (Game Boys, cabo e Poké Bolas).
library;

import 'package:flutter/material.dart';
import '../game/data.dart';
import 'fx/palette_image.dart';
import 'fx/phase5_palettes.dart';

class TradeAnimation extends StatefulWidget {
  final String giveSpecies;
  final String receiveSpecies;
  final VoidCallback? onCompleted;
  const TradeAnimation({
    super.key,
    required this.giveSpecies,
    required this.receiveSpecies,
    this.onCompleted,
  });

  @override
  State<TradeAnimation> createState() => _TradeAnimationState();
}

class _TradeAnimationState extends State<TradeAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );
    _anim.addStatusListener((status) {
      if (status == AnimationStatus.completed) widget.onCompleted?.call();
    });
    _anim.forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  Widget _mon(String species, double x, double y, List<Color> palette) {
    final sp = Data.species[species];
    if (sp == null) return const SizedBox.shrink();
    return Positioned(
      left: x,
      top: y,
      child: PaletteImage(
        asset: sp.frontAsset,
        size: 24,
        palette: sp.palette ?? palette,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final give = Data.species[widget.giveSpecies];
    final receive = Data.species[widget.receiveSpecies];
    return ColoredBox(
      color: const Color(0xFF071120),
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final t = _anim.value;
          final ballX = 24 + 104 * Curves.easeInOut.transform(t);
          final ballY = 40 + 18 * (t - 0.5).abs() * -1;
          return Stack(children: [
            Positioned(
              left: 10,
              top: 14,
              child: PaletteImage(
                asset: 'assets/images/ui/trade_game_boy.png',
                width: 48,
                height: 64,
                palette: Phase5Palettes.slots1,
              ),
            ),
            Positioned(
              left: 102,
              top: 14,
              child: PaletteImage(
                asset: 'assets/images/ui/trade_game_boy.png',
                width: 48,
                height: 64,
                palette: Phase5Palettes.slots4,
              ),
            ),
            Positioned(
              left: 68,
              top: 6,
              child: PaletteImage(
                asset: 'assets/images/ui/trade_link_cable.png',
                width: 24,
                height: 40,
                palette: Phase5Palettes.slots2,
              ),
            ),
            Positioned(
              left: 34,
              top: 0,
              child: PaletteImage(
                asset: 'assets/images/ui/trade_bubble.png',
                width: 16,
                height: 32,
                palette: Phase5Palettes.slots3,
              ),
            ),
            Positioned(
              left: 110,
              top: 0,
              child: PaletteImage(
                asset: 'assets/images/ui/trade_bubble.png',
                width: 16,
                height: 32,
                palette: Phase5Palettes.slots3,
              ),
            ),
            _mon(widget.giveSpecies, 22, 34,
                give?.palette ?? Phase5Palettes.redMon),
            _mon(widget.receiveSpecies, 114, 34,
                receive?.palette ?? Phase5Palettes.blueMon),
            Positioned(
              left: ballX,
              top: ballY,
              child: PaletteImage(
                asset: 'assets/images/ui/trade_cable_ball.png',
                width: 16,
                height: 16,
                palette: Phase5Palettes.slots2,
              ),
            ),
            Positioned(
              left: 8,
              top: 82,
              right: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    (give?.name ?? widget.giveSpecies).toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'PixelifySans',
                      fontSize: 8,
                      color: Color(0xFFFFEFFF),
                    ),
                  ),
                  Text(
                    (receive?.name ?? widget.receiveSpecies).toUpperCase(),
                    style: const TextStyle(
                      fontFamily: 'PixelifySans',
                      fontSize: 8,
                      color: Color(0xFFFFEFFF),
                    ),
                  ),
                ],
              ),
            ),
          ]);
        },
      ),
    );
  }
}
