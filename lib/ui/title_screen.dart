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
  bool _slotMode = false;
  int _slotCursor = 0;

  GameController get c => widget.ctrl;

  @override
  void initState() {
    super.initState();
    AudioService.instance.playBgm('bgm_title');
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
        'MÚSICA',
        'EFEITOS',
        'TOQUE: ${c.touchControls ? 'SIM' : 'NÃO'}',
        'SOM: ${c.muted ? 'NÃO' : 'SIM'}',
      ];

  bool _enabled(int i) => i != 1 || c.hasSave;

  void _onBtn(Btn b) {
    if (_slotMode) {
      _onSlotBtn(b);
      return;
    }
    final n = _confirmNew ? 2 : _items.length;
    if (!_confirmNew && (b == Btn.left || b == Btn.right)) {
      if (_cursor == 2 || _cursor == 3) {
        final delta = b == Btn.left ? -1 : 1;
        AudioService.instance.sfx('sfx_move');
        setState(() {
          if (_cursor == 2) {
            c.adjustBgm(delta);
          } else {
            c.adjustSfx(delta);
          }
        });
        return;
      }
    }
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_move');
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
      AudioService.instance.sfx('sfx_move');
      setState(() => _confirmNew = false);
      return;
    }
    if (b == Btn.a) {
      if (_confirmNew) {
        AudioService.instance.sfx('sfx_select');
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
    AudioService.instance.sfx('sfx_select');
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
        if (!c.hasSave) return;
        setState(() {
          _slotMode = true;
          _slotCursor = c.selectedSlot;
        });
      case 2:
        c.adjustBgm(1);
        setState(() {});
      case 3:
        c.adjustSfx(1);
        setState(() {});
      case 4:
        c.toggleTouch();
      case 5:
        c.toggleMute();
    }
  }

  void _onSlotBtn(Btn b) {
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_move');
      setState(() {
        final step = b == Btn.up ? -1 : 1;
        _slotCursor = (_slotCursor + step + 3) % 3;
      });
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_move');
      setState(() => _slotMode = false);
      return;
    }
    if (b == Btn.a) {
      final info =
          _slotCursor < c.saveSlots.length ? c.saveSlots[_slotCursor] : null;
      if (info == null) {
        AudioService.instance.sfx('sfx_menu_error');
        return;
      }
      AudioService.instance.sfx('sfx_select');
      c.setSelectedSlot(_slotCursor);
      setState(() => _slotMode = false);
      c.continueGame(slot: _slotCursor);
    }
  }

  String _slotLabel(int i) {
    final info = i < c.saveSlots.length ? c.saveSlots[i] : null;
    if (info == null) return '${i + 1} VAZIO';
    return '${i + 1} ${info.playerName} ${info.playTimeLabel} I${info.badges}';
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
            top: 1,
            left: 8,
            right: 8,
            height: 82,
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
          Positioned(
            top: 84,
            left: 0,
            right: 0,
            child: Center(
              child: Text('AVENTURA DE CRIATURAS',
                  style: Gb.text(size: 7, color: const Color(0xFF8FD4FF))),
            ),
          ),
          if (!_confirmNew && !_slotMode)
            Positioned(
              left: 30,
              right: 30,
              bottom: 2,
              child: GbBox(
                padding: const EdgeInsets.fromLTRB(2, 3, 4, 3),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < items.length; i++)
                    if (i == 2 || i == 3)
                      VolumeRow(
                        label: items[i],
                        selected: i == _cursor,
                        value: i == 2 ? c.bgmStep / 8 : c.sfxStep / 8,
                        height: 10,
                        onTap: () {
                          setState(() => _cursor = i);
                          _select(i);
                        },
                      )
                    else
                      MenuRow(
                        label: items[i],
                        selected: i == _cursor,
                        enabled: _enabled(i),
                        height: 10,
                        onTap: () {
                          setState(() => _cursor = i);
                          _select(i);
                        },
                      ),
                ]),
              ),
            ),
          if (_slotMode)
            Positioned(
              left: 24,
              right: 24,
              bottom: 2,
              child: GbBox(
                padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CONTINUAR', style: Gb.text(size: 8)),
                      const SizedBox(height: 2),
                      for (var i = 0; i < 3; i++)
                        MenuRow(
                          label: _slotLabel(i),
                          selected: i == _slotCursor,
                          enabled:
                              i < c.saveSlots.length && c.saveSlots[i] != null,
                          height: 11,
                          onTap: () {
                            setState(() => _slotCursor = i);
                            _onSlotBtn(Btn.a);
                          },
                        ),
                      const SizedBox(height: 2),
                      Text('A CARREGA   B VOLTA',
                          style: Gb.text(size: 6, color: Gb.mid)),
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
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('COMEÇAR DE NOVO?', style: Gb.text(size: 8)),
                      Text('O save atual será perdido.',
                          style: Gb.text(size: 7, color: Gb.mid)),
                      const SizedBox(height: 3),
                      MenuRow(
                        label: 'SIM',
                        selected: _confirmCursor == 0,
                        height: 10,
                        onTap: () {
                          AudioService.instance.sfx('sfx_select');
                          setState(() => _confirmNew = false);
                          c.newGame();
                        },
                      ),
                      MenuRow(
                        label: 'NÃO',
                        selected: _confirmCursor == 1,
                        height: 10,
                        onTap: () {
                          AudioService.instance.sfx('sfx_move');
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
