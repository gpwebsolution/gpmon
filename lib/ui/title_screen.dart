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
  bool _confirmNew = false;
  int _confirmCursor = 1;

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
    final n = _confirmNew ? 2 : _items.length;
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_move.wav');
      setState(() {
        final step = b == Btn.up ? -1 : 1;
        if (_confirmNew) {
          _confirmCursor = (_confirmCursor + step + 2) % 2;
        } else {
          _cursor = (_cursor + step + n) % n;
        }
      });
      return;
    }
    if (b == Btn.b && _confirmNew) {
      AudioService.instance.sfx('sfx_move.wav');
      setState(() => _confirmNew = false);
      return;
    }
    if (b == Btn.a) {
      if (_confirmNew) {
        AudioService.instance.sfx('sfx_select.wav');
        final start = _confirmCursor == 0;
        setState(() => _confirmNew = false);
        if (start) c.newGame();
      } else {
        _select(_cursor);
      }
    }
  }

  void _select(int i) {
    if (!_enabled(i)) return;
    AudioService.instance.sfx('sfx_select.wav');
    switch (i) {
      case 0:
        if (c.hasSave) {
          setState(() {
            _confirmNew = true;
            _confirmCursor = 1;
          });
          return;
        }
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
          if (!_confirmNew)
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
          if (_confirmNew)
            Positioned(
              left: 30,
              right: 30,
              bottom: 2,
              child: GbBox(
                padding: const EdgeInsets.fromLTRB(5, 4, 5, 4),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('COMEÇAR DE NOVO?', style: Gb.text(size: 8)),
                  Text('O save atual será perdido.', style: Gb.text(size: 7, color: Gb.mid)),
                  const SizedBox(height: 3),
                  MenuRow(
                    label: 'SIM',
                    selected: _confirmCursor == 0,
                    height: 11,
                    onTap: () {
                      AudioService.instance.sfx('sfx_select.wav');
                      setState(() => _confirmNew = false);
                      c.newGame();
                    },
                  ),
                  MenuRow(
                    label: 'NÃO',
                    selected: _confirmCursor == 1,
                    height: 11,
                    onTap: () {
                      AudioService.instance.sfx('sfx_move.wav');
                      setState(() => _confirmNew = false);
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
