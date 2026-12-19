/// Splash exibida enquanto saves, áudio e imagens são aquecidos.
library;

import 'package:flutter/material.dart';
import 'fx/palette_image.dart';
import 'fx/phase5_palettes.dart';

class BootSplash extends StatelessWidget {
  const BootSplash({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071120),
      body: Stack(children: [
        Positioned(
          left: 0,
          right: 0,
          top: 20,
          child: Center(
            child: PaletteImage(
              asset: 'assets/images/ui/splash_gamefreak_logo.png',
              width: 32,
              height: 48,
              palette: Phase5Palettes.gameFreak,
            ),
          ),
        ),
        Positioned(
          right: 38,
          top: 14,
          child: PaletteImage(
            asset: 'assets/images/ui/splash_falling_star.png',
            width: 8,
            height: 8,
            palette: Phase5Palettes.titleLogo2,
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 18,
          child: Center(
            child: PaletteImage(
              asset: 'assets/images/ui/splash_gamefreak_presents.png',
              width: 104,
              height: 8,
              palette: Phase5Palettes.gameFreak,
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Image(
                    image: AssetImage('assets/images/pokeball.png'),
                    width: 144,
                    filterQuality: FilterQuality.none,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'CARREGANDO...',
                  style: TextStyle(
                    fontFamily: 'PixelifySans',
                    fontSize: 16,
                    letterSpacing: 1.5,
                    color: Color(0xFF8FD4FF),
                  ),
                ),
                const SizedBox(height: 28),
                PaletteImage(
                  asset: 'assets/images/ui/splash_copyright.png',
                  width: 152,
                  height: 8,
                  palette: Phase5Palettes.titleLogo2,
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}
