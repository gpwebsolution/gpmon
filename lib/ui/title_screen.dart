/// Tela inicial: Novo Jogo / Continuar / alternar controles de toque.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import '../game/models.dart';
import 'fx/palette_image.dart';
import 'fx/phase5_palettes.dart';
import 'gb.dart';
import 'options_panel.dart';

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
  bool _confirmExit = false;
  int _exitCursor = 1;
  bool _slotMode = false;
  bool _optionsOpen = false;
  int _slotCursor = 0;
  bool _deleteSlotMode = false;
  int _deleteStage = 0;
  int? _discardedVersion;
  bool _noticeOpen = false;

  GameController get c => widget.ctrl;

  @override
  void initState() {
    super.initState();
    AudioService.instance.playBgm('bgm_title');
    _discardedVersion = SaveService.lastDiscardedSaveVersion;
    SaveService.lastDiscardedSaveVersion = null;
    _noticeOpen = _discardedVersion != null;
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
        Data.string('new_game', 'NOVO JOGO'),
        Data.string('continue', 'CONTINUAR'),
        Data.string('options', 'OPÇÕES'),
        Data.string('delete_save', 'APAGAR SAVE'),
      ];

  bool _enabled(int i) => (i != 1 && i != 3) || c.hasSave;

  void _onBtn(Btn b) {
    if (_noticeOpen) {
      if (b == Btn.a || b == Btn.b) {
        AudioService.instance.sfx('sfx_select');
        setState(() => _noticeOpen = false);
      }
      return;
    }
    if (_confirmExit) {
      _onExitBtn(b);
      return;
    }
    if (_slotMode) {
      _onSlotBtn(b);
      return;
    }
    final n = _confirmNew ? 2 : _items.length;
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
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
      AudioService.instance.sfx('sfx_cancel');
      setState(() => _confirmNew = false);
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() {
        _confirmExit = true;
        _exitCursor = 1;
      });
      return;
    }
    if (b == Btn.a) {
      if (_confirmNew) {
        AudioService.instance.sfx('sfx_select');
        final start = _confirmCursor == 0;
        setState(() => _confirmNew = false);
        if (start) c.startNewGame();
      } else {
        _select(_cursor);
      }
    }
  }

  void _onExitBtn(Btn b) {
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _exitCursor = 1 - _exitCursor);
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() => _confirmExit = false);
      return;
    }
    if (b == Btn.a) {
      AudioService.instance.sfx('sfx_select');
      if (_exitCursor == 0) {
        SystemNavigator.pop();
      } else {
        setState(() => _confirmExit = false);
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
        c.startNewGame();
      case 1:
        if (!c.hasSave) return;
        setState(() {
          _slotMode = true;
          _slotCursor = c.selectedSlot;
        });
      case 2:
        setState(() => _optionsOpen = true);
      case 3:
        if (!c.hasSave) return;
        setState(() {
          _slotMode = true;
          _deleteSlotMode = true;
          _slotCursor = c.selectedSlot;
        });
    }
  }

  void _onSlotBtn(Btn b) {
    if (_deleteStage > 0) {
      _onDeleteConfirm(b);
      return;
    }
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        final step = b == Btn.up ? -1 : 1;
        _slotCursor = (_slotCursor + step + 3) % 3;
      });
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() {
        _slotMode = false;
        _deleteSlotMode = false;
      });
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
      if (_deleteSlotMode) {
        setState(() {
          _deleteStage = 1;
          _confirmCursor = 1;
        });
        return;
      }
      c.setSelectedSlot(_slotCursor);
      setState(() => _slotMode = false);
      c.continueGame(slot: _slotCursor);
    }
  }

  void _onDeleteConfirm(Btn b) {
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() => _confirmCursor = 1 - _confirmCursor);
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      setState(() {
        _deleteStage = 0;
        _deleteSlotMode = false;
        _slotMode = false;
      });
      return;
    }
    if (b == Btn.a) {
      AudioService.instance.sfx('sfx_select');
      if (_confirmCursor != 0) {
        setState(() {
          _deleteStage = 0;
          _deleteSlotMode = false;
        });
        return;
      }
      if (_deleteStage == 1) {
        setState(() => _deleteStage = 2);
        return;
      }
      final slot = _slotCursor;
      setState(() => _deleteStage = 0);
      c.deleteSlot(slot).then((_) {
        if (!mounted) return;
        setState(() {
          _deleteSlotMode = false;
          _slotMode = false;
          if (!c.hasSave) _cursor = 0;
        });
      });
    }
  }

  String _slotLabel(int i) {
    final info = i < c.saveSlots.length ? c.saveSlots[i] : null;
    if (info == null) return '${i + 1} ${Data.string('empty_slot', 'VAZIO')}';
    final marker =
        info.testMode ? ' ${Data.string('save_test_marker', 'TESTE')}' : '';
    return '${i + 1} ${info.playerName} ${info.playTimeLabel} '
        'I${info.badgeCount}$marker';
  }

  /// Pokémon de destaque da tela-título (Pikachu) com a paleta da espécie no
  /// modo COR; no modo VERDE o [PaletteImage] devolve o PNG DMG original.
  Widget? _featuredPokemon() {
    if (!Data.isLoaded) return null;
    Species? featured;
    for (final sp in Data.species.values) {
      if (sp.dex == 25) {
        featured = sp;
        break;
      }
    }
    if (featured == null || featured.palette == null) return null;
    return IgnorePointer(
      child: PaletteImage(
        asset: featured.frontAsset,
        size: 34,
        palette: featured.palette!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final blueVersion = c.state.gameVersion == 'blue';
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
          if (_featuredPokemon() != null)
            Positioned(
              right: 2,
              bottom: 4,
              width: 34,
              height: 34,
              child: _featuredPokemon()!,
            ),
          Positioned(
            left: 3,
            top: 2,
            child: PaletteImage(
              asset: 'assets/images/ui/title_pokemon_logo.png',
              width: 104,
              height: 46,
              palette: Phase5Palettes.titleLogo2,
            ),
          ),
          Positioned(
            right: 2,
            top: 1,
            width: 42,
            height: 28,
            child: Image.asset(
              'assets/images/logo.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
          const Positioned(
            left: 1,
            top: 43,
            child: PaletteImage(
              asset: 'assets/images/ui/title_player.png',
              width: 28,
              height: 39,
              palette: Phase5Palettes.title,
            ),
          ),
          Positioned(
            right: 2,
            top: 44,
            child: PaletteImage(
              asset: blueVersion
                  ? 'assets/images/ui/title_blue_version.png'
                  : 'assets/images/ui/title_red_version.png',
              width: 64,
              height: 7,
              palette:
                  blueVersion ? Phase5Palettes.titleBlue : Phase5Palettes.title,
            ),
          ),
          const Positioned(
            right: 2,
            top: 53,
            child: PaletteImage(
              asset: 'assets/images/ui/title_gamefreak_inc.png',
              width: 56,
              height: 7,
              palette: Phase5Palettes.gameFreak,
            ),
          ),
          Positioned(
            top: 85,
            left: 0,
            right: 0,
            child: Center(
              child: Text(Data.string('subtitle', 'AVENTURA DE CRIATURAS'),
                  style: Gb.text(size: 7, color: const Color(0xFF8FD4FF))),
            ),
          ),
          if (!_confirmNew && !_confirmExit && !_slotMode && !_optionsOpen)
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
                      Text(
                          _deleteSlotMode
                              ? Data.string('delete_save', 'APAGAR SAVE')
                              : Data.string('continue', 'CONTINUAR'),
                          style: Gb.text(size: 8)),
                      const SizedBox(height: 2),
                      for (var i = 0; i < 3; i++) ...[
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
                        if (i < c.saveSlots.length && c.saveSlots[i] != null)
                          Padding(
                            padding: const EdgeInsets.only(left: 10, bottom: 1),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              Text('¥${c.saveSlots[i]!.money}',
                                  style: Gb.text(size: 6, color: Gb.mid)),
                              for (var b = 0; b < badgeNames.length; b++)
                                if (c.saveSlots[i]!.hasBadge(b))
                                  PixelImage(badgeIconAsset(b), size: 7),
                            ]),
                          ),
                      ],
                      const SizedBox(height: 2),
                      Text(
                          _deleteSlotMode
                              ? Data.string('delete_hint', 'A APAGA   B VOLTA')
                              : Data.string('load_hint', 'A CARREGA   B VOLTA'),
                          style: Gb.text(size: 6, color: Gb.mid)),
                    ]),
              ),
            ),
          if (_deleteStage > 0)
            Positioned(
              left: 20,
              right: 20,
              bottom: 2,
              child: GbBox(
                padding: const EdgeInsets.fromLTRB(5, 4, 5, 4),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          _deleteStage == 1
                              ? Data.string('delete_confirm_1',
                                  'APAGAR O SAVE DESTE SLOT?')
                              : Data.string('delete_confirm_2',
                                  'TEM CERTEZA? NÃO PODE DESFAZER.'),
                          style: Gb.text(size: 8)),
                      if (_deleteStage == 2)
                        Text(_slotLabel(_slotCursor),
                            style: Gb.text(size: 7, color: Gb.mid)),
                      const SizedBox(height: 3),
                      MenuRow(
                        label: Data.string('yes', 'SIM'),
                        selected: _confirmCursor == 0,
                        height: 10,
                        onTap: () {
                          setState(() => _confirmCursor = 0);
                          _onDeleteConfirm(Btn.a);
                        },
                      ),
                      MenuRow(
                        label: Data.string('no', 'NÃO'),
                        selected: _confirmCursor == 1,
                        height: 10,
                        onTap: () {
                          setState(() => _confirmCursor = 1);
                          _onDeleteConfirm(Btn.a);
                        },
                      ),
                    ]),
              ),
            ),
          if (_optionsOpen)
            Positioned.fill(
              child: OptionsPanel(
                ctrl: c,
                onClose: () => setState(() => _optionsOpen = false),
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
                      Text(Data.string('confirm_new', 'COMEÇAR DE NOVO?'),
                          style: Gb.text(size: 8)),
                      Text(
                          Data.string(
                              'confirm_new_warn', 'O save atual será perdido.'),
                          style: Gb.text(size: 7, color: Gb.mid)),
                      const SizedBox(height: 3),
                      MenuRow(
                        label: Data.string('yes', 'SIM'),
                        selected: _confirmCursor == 0,
                        height: 10,
                        onTap: () {
                          AudioService.instance.sfx('sfx_select');
                          setState(() => _confirmNew = false);
                          c.startNewGame();
                        },
                      ),
                      MenuRow(
                        label: Data.string('no', 'NÃO'),
                        selected: _confirmCursor == 1,
                        height: 10,
                        onTap: () {
                          AudioService.instance.sfx('sfx_cancel');
                          setState(() => _confirmNew = false);
                        },
                      ),
                    ]),
              ),
            ),
          if (_noticeOpen)
            Positioned(
              left: 24,
              right: 24,
              bottom: 2,
              child: GbBox(
                padding: const EdgeInsets.fromLTRB(5, 4, 5, 4),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          Data.string('old_save_removed',
                              'SAVE ANTIGO INCOMPATÍVEL.\nELE FOI REMOVIDO.'),
                          style: Gb.text(size: 7)),
                      if (_discardedVersion != null)
                        Text('v$_discardedVersion',
                            style: Gb.text(size: 6, color: Gb.mid)),
                      const SizedBox(height: 3),
                      Text(Data.string('old_save_hint', 'A CONTINUA'),
                          style: Gb.text(size: 6, color: Gb.mid)),
                    ]),
              ),
            ),
          if (_confirmExit)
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
                      Text(Data.string('quit_confirm', 'SAIR DO JOGO?'),
                          style: Gb.text(size: 8)),
                      const SizedBox(height: 3),
                      MenuRow(
                        label: Data.string('yes', 'SIM'),
                        selected: _exitCursor == 0,
                        height: 10,
                        onTap: () {
                          AudioService.instance.sfx('sfx_select');
                          SystemNavigator.pop();
                        },
                      ),
                      MenuRow(
                        label: Data.string('no', 'NÃO'),
                        selected: _exitCursor == 1,
                        height: 10,
                        onTap: () {
                          AudioService.instance.sfx('sfx_cancel');
                          setState(() => _confirmExit = false);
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
