/// Tela inicial: Novo Jogo / Continuar / alternar controles de toque.
library;
import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/input.dart';
import 'gb.dart';

class TitleScreen extends StatefulWidget {
  final GameController ctrl;
  const TitleScreen({super.key, required this.ctrl});

  @override
  State<TitleScreen> createState() => _TitleScreenState();
}

class _TitleScreenState extends State<TitleScreen> {
  int _cursor = 0;

  GameController get c => widget.ctrl;

  @override
  void initState() {
    super.initState();
    AudioService.instance.playBgm('bgm_title.wav');
    c.input.push(_onBtn);
    c.addListener(_onCtrl);
  }

  @override
  void dispose() {
    c.input.remove(_onBtn);
    c.removeListener(_onCtrl);
    super.dispose();
  }

  void _onCtrl() {
    if (mounted) setState(() {});
  }

  List<String> get _items => [
        'NOVO JOGO',
        'CONTINUAR',
        'TOQUE: ${c.touchControls ? 'SIM' : 'NÃO'}',
        'SOM: ${c.muted ? 'NÃO' : 'SIM'}',
      ];

  bool _enabled(int i) => i != 1 || c.hasSave;

  void _onBtn(Btn b) {
    final n = _items.length;
    if (b == Btn.up) {
      AudioService.instance.sfx('sfx_move.wav');
      setState(() => _cursor = (_cursor - 1 + n) % n);
    }
    if (b == Btn.down) {
      AudioService.instance.sfx('sfx_move.wav');
      setState(() => _cursor = (_cursor + 1) % n);
    }
    if (b == Btn.a) {
      AudioService.instance.sfx('sfx_select.wav');
      _select(_cursor);
    }
  }

  void _select(int i) {
    if (!_enabled(i)) return;
    switch (i) {
      case 0:
        c.newGame();
      case 1:
        c.continueGame();
      case 2:
        c.toggleTouch();
      case 3:
        c.toggleMute();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return GbScaled(
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF071120),
          image: DecorationImage(
            image: AssetImage('assets/images/title_bg.png'),
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
          ),
        ),
        child: Stack(children: [
          Positioned(
            top: 2,
            left: 2,
            right: 2,
            height: 54,
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
          Positioned(
            top: 57,
            left: 0,
            right: 0,
            child: Center(
              child: Text('AVENTURA DE CRIATURAS',
                  style: Gb.text(size: 7, color: const Color(0xFF8FD4FF))),
            ),
          ),
          Positioned(
            top: 66,
            left: 0,
            right: 0,
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: const [
              PixelImage('assets/images/creatures/brasito_front.png', size: 26),
              PixelImage('assets/images/creatures/gotinha_front.png', size: 26),
              PixelImage('assets/images/creatures/folhinha_front.png', size: 26),
            ]),
          ),
          Positioned(
            left: 30,
            right: 30,
            bottom: 2,
            child: GbBox(
              padding: const EdgeInsets.fromLTRB(2, 3, 4, 3),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < items.length; i++)
                  MenuRow(
                    label: items[i],
                    selected: i == _cursor,
                    enabled: _enabled(i),
                    height: 11,
                    onTap: () {
                      setState(() => _cursor = i);
                      _select(i);
                    },
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
