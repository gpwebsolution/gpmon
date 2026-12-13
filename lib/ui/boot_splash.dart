/// Splash exibida enquanto saves, áudio e imagens são aquecidos.
library;

import 'package:flutter/material.dart';

class BootSplash extends StatelessWidget {
  const BootSplash({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF071120),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Image(
                  image: AssetImage('assets/images/pokeball.png'),
                  width: 208,
                  filterQuality: FilterQuality.none,
                ),
              ),
              SizedBox(height: 18),
              Text(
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
