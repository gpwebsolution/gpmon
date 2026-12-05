/// Tela inicial: Novo Jogo / Continuar / alternar controles de toque.
import 'package:flutter/material.dart';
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
      ];

  bool _enabled(int i) => i != 1 || c.hasSave;

  void _onBtn(Btn b) {
    final n = _items.length;
    if (b == Btn.up) setState(() => _cursor = (_cursor - 1 + n) % n);
    if (b == Btn.down) setState(() => _cursor = (_cursor + 1) % n);
    if (b == Btn.a) _select(_cursor);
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
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return GbScaled(
      child: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF204838),
          image: DecorationImage(
            image: AssetImage('assets/images/title_bg.png'),
            fit: BoxFit.fill,
            filterQuality: FilterQuality.none,
          ),
        ),
        child: Stack(children: [
          Positioned(
            top: 10,
            left: 0,
            right: 0,
            child: Column(children: [
              Text('LUMINA',
                  style: Gb.text(size: 20, color: const Color(0xFFF8E868))),
              Text('QUEST',
                  style: Gb.text(size: 20, color: const Color(0xFFF8E868))),
              const SizedBox(height: 2),
              Text('Aventura de Criaturas', style: Gb.text(size: 7, color: const Color(0xFFB8E8B8))),
            ]),
          ),
          Positioned(
            top: 62,
            left: 0,
            right: 0,
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: const [
              PixelImage('assets/images/creatures/brasito_front.png', size: 40),
              PixelImage('assets/images/creatures/gotinha_front.png', size: 40),
              PixelImage('assets/images/creatures/folhinha_front.png', size: 40),
            ]),
          ),
          Positioned(
            left: 36,
            right: 36,
            bottom: 8,
            child: GbBox(
              padding: const EdgeInsets.fromLTRB(2, 4, 4, 4),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                for (var i = 0; i < items.length; i++)
                  MenuRow(
                    label: items[i],
                    selected: i == _cursor,
                    enabled: _enabled(i),
                    height: 13,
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
