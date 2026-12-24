/// Tela de opções compartilhada pelo título e pela pausa.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import '../game/options.dart';
import 'gb.dart';
import 'fx/palette.dart';
import 'fx/red_font.dart';

enum _Page { options, keys, access }

enum OptionsPanelMode { game, settings }

class OptionsPanel extends StatefulWidget {
  final GameController ctrl;
  final VoidCallback onClose;
  final OptionsPanelMode mode;

  const OptionsPanel({
    super.key,
    required this.ctrl,
    required this.onClose,
    this.mode = OptionsPanelMode.game,
  });

  @override
  State<OptionsPanel> createState() => _OptionsPanelState();
}

class _OptionsPanelState extends State<OptionsPanel> {
  static const int _settingsRows = 15;
  static const int _keyRows = 10;
  static const int _keyBack = 9;
  static const int _keyReset = 8;
  static const int _accessRows = 5;
  static const double _rowHeight = 8;
  static const double _fontScale = 0.75;
  static const double _valueWidth = 58;

  final ScrollController _scroll = ScrollController();
  int _cursor = 0;
  _Page _page = _Page.options;
  bool _capturing = false;
  Btn? _captureBtn;

  GameController get c => widget.ctrl;

  String _t(String key, String fallback) => Data.string(key, fallback);

  String _fmt(String key, Map<String, String> args, String fallback) =>
      Data.format(key, args, fallback);

  @override
  void initState() {
    super.initState();
    c.input.push(_onBtn);
  }

  @override
  void dispose() {
    if (_capturing) HardwareKeyboard.instance.removeHandler(_captureKey);
    c.capturingKey = false;
    c.input.remove(_onBtn);
    _scroll.dispose();
    super.dispose();
  }

  bool get _isSettings => widget.mode == OptionsPanelMode.settings;

  int get _optionRows => _settingsRows;

  int get _rowCount => switch (_page) {
        _Page.keys => _keyRows,
        _Page.access => _accessRows,
        _Page.options => _optionRows,
      };

  // Controla menus, ajustes e captura de teclas.
  void _onBtn(Btn b) {
    if (_capturing) {
      if (b == Btn.b) _endCapture();
      return;
    }
    if (b == Btn.up || b == Btn.down) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        final step = b == Btn.up ? -1 : 1;
        _cursor = (_cursor + step + _rowCount) % _rowCount;
      });
      _scrollToCursor();
      return;
    }
    if (b == Btn.left || b == Btn.right) {
      final delta = b == Btn.left ? -1 : 1;
      if (_page == _Page.keys && _cursor < Btn.values.length) {
        _beginCapture(Btn.values[_cursor]);
      } else if (_page == _Page.options) {
        _adjust(delta);
      } else if (_page == _Page.access) {
        _adjustAccess(delta);
      }
      return;
    }
    if (b == Btn.b || b == Btn.start) {
      if (_page == _Page.options) {
        _close();
      } else {
        _backToOptions();
      }
      return;
    }
    if (b == Btn.a) _activate();
  }

  // Executa a ação da linha selecionada na página.
  void _activate() {
    switch (_page) {
      case _Page.options:
        if (_cursor == 12) {
          AudioService.instance.sfx('sfx_select');
          setState(() {
            _page = _Page.keys;
            _cursor = 0;
          });
          _scrollToCursor(reset: true);
        } else if (_cursor == 13) {
          AudioService.instance.sfx('sfx_select');
          setState(() {
            _page = _Page.access;
            _cursor = 0;
          });
          _scrollToCursor(reset: true);
        } else if (_cursor == _optionRows - 1) {
          _close();
        } else {
          _adjust(1);
        }
      case _Page.keys:
        if (_cursor < Btn.values.length) {
          _beginCapture(Btn.values[_cursor]);
        } else if (_cursor == _keyReset) {
          AudioService.instance.sfx('sfx_select');
          c.resetKeyBindings();
          setState(() {});
        } else if (_cursor == _keyBack) {
          _backToOptions();
        }
      case _Page.access:
        if (_cursor == _accessRows - 1) {
          _backToOptions();
        } else {
          _adjustAccess(1);
        }
    }
  }

  void _backToOptions() {
    AudioService.instance.sfx('sfx_cancel');
    setState(() {
      final back = _page == _Page.keys ? 12 : 13;
      _page = _Page.options;
      _cursor = back;
    });
    _scrollToCursor();
  }

  // Rola a lista para manter a linha visível.
  void _scrollToCursor({bool reset = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final pos = _scroll.position;
      if (reset) {
        _scroll.jumpTo(0);
        return;
      }
      final top = _cursor * _rowHeight;
      final bottom = top + _rowHeight;
      final viewTop = pos.pixels;
      final viewBottom = viewTop + pos.viewportDimension;
      if (top < viewTop) {
        _scroll.jumpTo(top.clamp(0.0, pos.maxScrollExtent));
      } else if (bottom > viewBottom) {
        _scroll.jumpTo(
          (bottom - pos.viewportDimension).clamp(0.0, pos.maxScrollExtent),
        );
      }
    });
  }

  // Aplica o ajuste da opção selecionada.
  void _adjust(int delta) {
    AudioService.instance.sfx('sfx_select');
    switch (_cursor) {
      case 0:
        c.cycleTextSpeed(delta);
      case 1:
        c.toggleBattleAnimations();
      case 2:
        c.cycleBattleStyle(delta);
      case 3:
        c.cycleColorMode(delta);
      case 4:
        c.cycleLanguage(delta);
      case 5:
        unawaited(c.toggleMute());
      case 6:
        unawaited(c.adjustMaster(delta));
      case 7:
        unawaited(c.adjustBgm(delta));
      case 8:
        unawaited(c.adjustSfx(delta));
      case 9:
        c.toggleTouch();
      case 10:
        c.cycleDpadSensitivity(delta);
      case 11:
        c.cycleScreenMode(delta);
    }
    if (mounted) setState(() {});
  }

  void _adjustAccess(int delta) {
    AudioService.instance.sfx('sfx_select');
    switch (_cursor) {
      case 0:
        c.toggleHighContrast();
      case 1:
        c.cycleTextSize(delta);
      case 2:
        c.toggleReduceFlashes();
      case 3:
        c.toggleVibration();
    }
    if (mounted) setState(() {});
  }

  // Começa a capturar uma nova tecla para o botão.
  void _beginCapture(Btn btn) {
    if (_capturing) return;
    AudioService.instance.sfx('sfx_select');
    c.capturingKey = true;
    HardwareKeyboard.instance.addHandler(_captureKey);
    setState(() {
      _capturing = true;
      _captureBtn = btn;
    });
  }

  // Registra a tecla pressionada ou cancela com ESC.
  bool _captureKey(KeyEvent e) {
    if (!_capturing) return false;
    if (e is! KeyDownEvent) return true;
    if (e.logicalKey == LogicalKeyboardKey.escape) {
      _endCapture();
      return true;
    }
    final btn = _captureBtn;
    if (btn != null) c.bindKey(btn, e.logicalKey);
    _endCapture();
    return true;
  }

  void _endCapture() {
    HardwareKeyboard.instance.removeHandler(_captureKey);
    c.capturingKey = false;
    if (!mounted) return;
    setState(() {
      _capturing = false;
      _captureBtn = null;
    });
  }

  void _close() {
    AudioService.instance.sfx('sfx_cancel');
    widget.onClose();
  }

  List<String> get _labels => [
        _t('opt_text', 'VELOCIDADE'),
        _t('opt_animations', 'ANIMAÇÃO'),
        _t('opt_battle_style', 'ESTILO'),
        _t('opt_palette', 'PALETA'),
        _t('opt_language', 'IDIOMA'),
        _t('opt_sound', 'SOM'),
        _t('opt_volume', 'VOLUME'),
        _t('opt_music', 'MÚSICA'),
        _t('opt_effects', 'EFEITOS'),
        _t('opt_controls', 'CONTROLES'),
        _t('opt_dpad', 'D-PAD'),
        _t('opt_screen', 'TELA'),
        _t('opt_keys', 'TECLAS'),
        _t('opt_access', 'ACESSO'),
        _t('opt_back', 'VOLTAR'),
      ];

  String _value(int i) {
    return switch (i) {
      0 => switch (normalizeTextSpeed(c.textSpeed)) {
          textSpeedSlow => _t('opt_slow', 'LENTO'),
          textSpeedFast => _t('opt_fast', 'RÁPIDO'),
          _ => _t('opt_medium', 'MÉDIO'),
        },
      1 => c.battleAnimations ? _t('yes', 'SIM') : _t('no', 'NÃO'),
      2 => battleStyleLabel(c.battleStyle),
      3 => normalizeColorMode(c.colorMode) == colorModeGb
          ? _t('opt_color_gb', 'GAME BOY')
          : _t('opt_color_sgb', 'SUPER GB'),
      4 => c.language == languageEn
          ? _t('lang_en', 'INGLÊS')
          : _t('lang_pt', 'PORTUGUÊS'),
      5 => c.muted ? _t('no', 'NÃO') : _t('yes', 'SIM'),
      9 => c.touchControls
          ? _t('opt_touch', 'TOQUE')
          : _t('opt_keyboard', 'TECLADO'),
      10 => switch (normalizeDpadSensitivity(c.dpadSensitivity)) {
          dpadSlow => _t('opt_slow', 'LENTO'),
          dpadFast => _t('opt_fast', 'RÁPIDO'),
          _ => _t('opt_normal', 'NORMAL'),
        },
      11 => normalizeScreenMode(c.screenMode) == screenModeWide
          ? _t('opt_wide', 'AMPLA')
          : _t('opt_default', 'PADRÃO'),
      12 => _t('opt_edit', 'EDITAR'),
      13 => _t('opt_open', 'ABRIR'),
      _ => '',
    };
  }

  String get _help {
    return switch (_cursor) {
      0 => _t('help_text', 'Velocidade das falas.'),
      1 => _t('help_animations', 'Efeitos de batalha.'),
      2 => _t('help_battle_style', 'MUDANÇA pergunta após vencer; FIXO não.'),
      3 => _t('help_palette', 'Cores GAME BOY ou SUPER GAME BOY.'),
      4 => _t('help_language', 'Idioma da interface.'),
      5 => _t('help_sound', 'Liga/desliga áudio.'),
      6 => _t('help_volume', 'Volume geral.'),
      7 => _t('help_music', 'Volume da música.'),
      8 => _t('help_effects', 'Volume dos efeitos.'),
      9 => _t('help_controls', 'D-Pad na tela.'),
      10 => _t('help_dpad', 'Repetição do D-Pad.'),
      11 => _t('help_screen', 'PADRÃO mantém 160x144; AMPLA revela mais.'),
      12 => _t('help_keys', 'Remapear teclas.'),
      13 => _t('help_access', 'Contraste e fonte.'),
      _ => _t('help_back', 'Sair dos ajustes.'),
    };
  }

  List<String> get _keyLabels => [
        _t('keys_up', 'CIMA'),
        _t('keys_down', 'BAIXO'),
        _t('keys_left', 'ESQUERDA'),
        _t('keys_right', 'DIREITA'),
        _t('keys_a', 'BOTÃO A'),
        _t('keys_b', 'BOTÃO B'),
        _t('keys_start', 'START'),
        _t('keys_select', 'SELECT'),
        _t('keys_reset', 'RESTAURAR'),
        _t('keys_back', 'VOLTAR'),
      ];

  String _keyValue(int i) {
    if (i >= Btn.values.length) return '';
    return c.keyBindings.labelFor(Btn.values[i]);
  }

  String get _keyHelp {
    if (_capturing) {
      final btn = _captureBtn;
      final name = btn == null ? '' : _keyLabels[btn.index];
      return _fmt('keys_press', {'name': name}, 'PRESSIONE: $name');
    }
    if (_cursor < Btn.values.length) {
      return _t('keys_hint', 'A ou DIREITA troca.');
    }
    if (_cursor == _keyReset) {
      return _t('keys_reset_hint', 'Restaura o padrão.');
    }
    return _t('keys_back_hint', 'Volta às opções.');
  }

  List<String> get _accessLabels => [
        _t('access_contrast', 'CONTRASTE'),
        _t('access_font', 'FONTE'),
        _t('access_flashes', 'FLASHES'),
        _t('access_vibration', 'VIBRAÇÃO'),
        _t('opt_back', 'VOLTAR'),
      ];

  String _accessValue(int i) => switch (i) {
        0 =>
          c.highContrast ? _t('opt_high', 'ALTO') : _t('opt_normal', 'NORMAL'),
        1 => c.textSize == textSizeLarge
            ? _t('opt_large', 'GRANDE')
            : _t('opt_normal', 'NORMAL'),
        2 => c.reduceFlashes
            ? _t('opt_reduced', 'REDUZIDOS')
            : _t('opt_normals', 'NORMAIS'),
        3 => c.vibration ? _t('yes', 'SIM') : _t('no', 'NÃO'),
        _ => '',
      };

  String get _accessHelp => switch (_cursor) {
        0 => _t('access_help_contrast', 'Preto/branco mais fortes.'),
        1 => _t('access_help_font', 'Tamanho do texto da interface.'),
        2 => _t('access_help_flashes', 'Limita flashes e inversões.'),
        3 => _t('access_help_vibration', 'Vibração leve nos botões.'),
        _ => _t('access_help_back', 'Volta às opções.'),
      };

  @override
  Widget build(BuildContext context) => switch (_page) {
        _Page.options => _optionsBox(),
        _Page.keys => _keysBox(),
        _Page.access => _accessBox(),
      };

  Widget _optionsBox() {
    final rows = <Widget>[];
    for (var i = 0; i < _labels.length; i++) {
      if (i >= 6 && i <= 8) {
        rows.add(_volumeRow(
          i,
          _labels[i],
          switch (i) {
            6 => c.masterStep / 8,
            7 => c.bgmStep / 8,
            _ => c.sfxStep / 8,
          },
        ));
      } else {
        rows.add(
            _valueRow(i, _labels[i], _value(i), opensPage: i == 12 || i == 13));
      }
    }
    return _frame(
      title: _isSettings
          ? _t('settings_title', 'AJUSTES')
          : _t('opt_title', 'OPTION'),
      hint: _t('opt_change', 'A ALTERA'),
      rows: rows,
      help: _help,
      footer: _t('opt_footer', 'B VOLTA  < > AJUSTA'),
    );
  }

  Widget _keysBox() => _frame(
        title: _t('keys_title', 'TECLAS'),
        hint: _t('keys_change', 'A TROCA'),
        rows: [
          for (var i = 0; i < _keyLabels.length; i++)
            _valueRow(i, _keyLabels[i], _keyValue(i)),
        ],
        help: _keyHelp,
        helpColor: _capturing ? Gb.ink : Gb.mid,
        footer: _capturing
            ? _t('keys_cancel', 'ESC CANCELA')
            : _t('opt_back_footer', 'B VOLTA'),
      );

  Widget _accessBox() => _frame(
        title: _t('access_title', 'ACESSO'),
        hint: _t('opt_change', 'A ALTERA'),
        rows: [
          for (var i = 0; i < _accessLabels.length; i++)
            _valueRow(i, _accessLabels[i], _accessValue(i)),
        ],
        help: _accessHelp,
        footer: _t('opt_footer', 'B VOLTA  < > AJUSTA'),
      );

  // Monta a moldura com título, linhas, ajuda e rodapé.
  Widget _frame({
    required String title,
    required String hint,
    required List<Widget> rows,
    required String help,
    required String footer,
    Color helpColor = Gb.mid,
  }) {
    return GbBox(
      padding: const EdgeInsets.fromLTRB(4, 3, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 10,
            child: Row(children: [
              RedText(title, style: Gb.text(size: 8)),
              const Spacer(),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: RedText(
                    hint,
                    maxLines: 1,
                    softWrap: false,
                    scale: _fontScale,
                    style: Gb.text(size: 6, color: Gb.mid),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 1),
          Expanded(
            child: SingleChildScrollView(
              key: const Key('optionsScroll'),
              controller: _scroll,
              physics: const ClampingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: rows,
              ),
            ),
          ),
          const SizedBox(height: 1),
          SizedBox(
            height: 15,
            child: RedText(
              help,
              maxLines: 2,
              scale: _fontScale,
              style: Gb.text(size: 6, color: helpColor),
            ),
          ),
          const SizedBox(height: 1),
          SizedBox(
            height: 8,
            child: RedText(
              footer,
              maxLines: 1,
              softWrap: false,
              scale: _fontScale,
              style: Gb.text(size: 6, color: Gb.mid),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rowShell({
    Key? key,
    required bool selected,
    required String label,
    required Widget trailing,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: _rowHeight,
        color: selected ? PaletteService.colorOf(context, Gb.shade) : null,
        child: Row(children: [
          SizedBox(
            width: 7,
            child: selected ? const PixelCursor(size: 7) : null,
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RedText(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  scale: _fontScale,
                  style: Gb.text(size: 6),
                ),
              ),
            ),
          ),
          const SizedBox(width: 2),
          SizedBox(
            width: _valueWidth,
            child: Align(
              alignment: Alignment.centerRight,
              child: trailing,
            ),
          ),
        ]),
      ),
    );
  }

  Widget _valueRow(
    int i,
    String label,
    String value, {
    bool opensPage = false,
  }) {
    return _rowShell(
      key: ValueKey('optionsRow$i'),
      selected: i == _cursor,
      label: label,
      trailing: value.isEmpty
          ? const SizedBox.shrink()
          : FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: RedText(
                value,
                maxLines: 1,
                softWrap: false,
                scale: _fontScale,
                style: Gb.text(size: 6, color: Gb.mid),
              ),
            ),
      onTap: () {
        if (_capturing) return;
        setState(() => _cursor = i);
        _scrollToCursor();
        if (_page == _Page.options) {
          if (opensPage || i == _optionRows - 1) {
            _activate();
          } else {
            _adjust(1);
          }
        } else if (_page == _Page.access) {
          if (i == _accessRows - 1) {
            _backToOptions();
          } else {
            _adjustAccess(1);
          }
        } else {
          _activate();
        }
      },
    );
  }

  Widget _volumeRow(int i, String label, double value) {
    final filled = (value.clamp(0.0, 1.0) * 8).round().clamp(0, 8);
    return _rowShell(
      key: ValueKey('optionsRow$i'),
      selected: i == _cursor,
      label: label,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        for (var n = 0; n < 8; n++)
          Container(
            width: 3,
            height: 7,
            margin: const EdgeInsets.only(left: 1),
            decoration: BoxDecoration(
              color: PaletteService.colorOf(
                context,
                n < filled ? Gb.ink : Gb.shade,
              ),
              border: Border.all(
                color: PaletteService.colorOf(context, Gb.ink),
                width: 0.5,
              ),
            ),
          ),
      ]),
      onTap: () {
        if (_capturing) return;
        setState(() => _cursor = i);
        _scrollToCursor();
        _adjust(1);
      },
    );
  }
}
