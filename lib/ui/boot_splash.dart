/// Splash exibida enquanto saves, áudio e imagens são aquecidos.
library;

import 'package:flutter/material.dart';
import 'fx/red_font.dart';

class BootSplash extends StatelessWidget {
  const BootSplash({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF071120),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          // Centraliza os elementos em uma coluna vertical.
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: Image(
                  image: AssetImage('assets/images/logo.png'),
                  width: 160,
                  height: 107,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              const SizedBox(height: 12),
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: Image(
                  image: AssetImage('assets/images/pokeball.png'),
                  width: 56,
                  filterQuality: FilterQuality.none,
                ),
              ),
              const SizedBox(height: 12),
              // Texto que indica que o jogo ainda está carregando.
              const RedText(
                'CARREGANDO...',
                style: TextStyle(
                  fontFamily: 'PixelifySans',
                  fontSize: 16,
                  letterSpacing: 1.5,
                  color: Color(0xFF8FD4FF),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
