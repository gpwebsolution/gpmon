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

enum _Page { options, keys, access }

class OptionsPanel extends StatefulWidget {
  final GameController ctrl;
  final VoidCallback onClose;

  const OptionsPanel({
    super.key,
    required this.ctrl,
    required this.onClose,
  });

  @override
  State<OptionsPanel> createState() => _OptionsPanelState();
}

class _OptionsPanelState extends State<OptionsPanel> {
  static const int _optionRows = 16;
  static const int _keyRows = 10;
  static const int _keyBack = 9;
  static const int _keyReset = 8;
  static const int _accessRows = 7;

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
    super.dispose();
  }

  int get _rowCount => switch (_page) {
        _Page.keys => _keyRows,
        _Page.access => _accessRows,
        _Page.options => _optionRows,
      };

  double get _height => switch (_page) {
        _Page.options => 5.5,
        _ => 9,
      };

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
    if (b == Btn.b) {
      if (_page == _Page.options) {
        _close();
      } else {
        _backToOptions();
      }
      return;
    }
    if (b == Btn.a) _activate();
  }

  void _activate() {
    switch (_page) {
      case _Page.options:
        if (_cursor == 5) {
          AudioService.instance.sfx('sfx_select');
          setState(() {
            _page = _Page.keys;
            _cursor = 0;
          });
        } else if (_cursor == 6) {
          AudioService.instance.sfx('sfx_select');
          setState(() {
            _page = _Page.access;
            _cursor = 0;
          });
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
      final back = _page == _Page.keys ? 5 : 6;
      _page = _Page.options;
      _cursor = back;
    });
  }

  void _adjust(int delta) {
    AudioService.instance.sfx('sfx_select');
    switch (_cursor) {
      case 0:
        c.cycleTextSpeed(delta);
      case 1:
        c.toggleBattleAnimations();
      case 2:
        c.cycleColorMode(delta);
      case 3:
        c.toggleTouch();
      case 4:
        c.cycleDpadSensitivity(delta);
      case 7:
        c.cycleLanguage(delta);
      case 8:
        unawaited(c.toggleMute());
      case 9:
        unawaited(c.adjustMaster(delta));
      case 10:
        unawaited(c.adjustBgm(delta));
      case 11:
        unawaited(c.adjustSfx(delta));
      case 12:
        c.cycleScreenMode(delta);
      case 13:
        c.toggleTestMode();
      case 14:
        c.toggleShiny();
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
      case 4:
        c.toggleDayNight();
      case 5:
        c.toggleWeather();
    }
    if (mounted) setState(() {});
  }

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
        _t('opt_text', 'TEXTO'),
        _t('opt_animations', 'ANIMAÇÕES'),
        _t('opt_palette', 'PALETA'),
        _t('opt_controls', 'CONTROLES'),
        _t('opt_dpad', 'D-PAD'),
        _t('opt_keys', 'TECLAS'),
        _t('opt_access', 'ACESSO'),
        _t('opt_language', 'IDIOMA'),
        _t('opt_sound', 'SOM'),
        _t('opt_volume', 'VOLUME'),
        _t('opt_music', 'MÚSICA'),
        _t('opt_effects', 'EFEITOS'),
        _t('opt_screen', 'TELA'),
        _t('opt_test_mode', 'MODO TESTE'),
        _t('opt_shiny', 'BRILHANTES'),
        _t('opt_back', 'VOLTAR'),
      ];

  String _value(int i) => switch (i) {
        0 => switch (normalizeTextSpeed(c.textSpeed)) {
            textSpeedSlow => _t('opt_slow', 'LENTO'),
            textSpeedFast => _t('opt_fast', 'RÁPIDO'),
            _ => _t('opt_medium', 'MÉDIO'),
          },
        1 => c.battleAnimations ? _t('yes', 'SIM') : _t('no', 'NÃO'),
        2 => colorModeLabel(c.colorMode),
        3 => c.touchControls
            ? _t('opt_touch', 'TOQUE')
            : _t('opt_keyboard', 'TECLADO'),
        4 => switch (normalizeDpadSensitivity(c.dpadSensitivity)) {
            dpadSlow => _t('opt_slow', 'LENTO'),
            dpadFast => _t('opt_fast', 'RÁPIDO'),
            _ => _t('opt_normal', 'NORMAL'),
          },
        5 => _t('opt_edit', 'EDITAR'),
        6 => _t('opt_open', 'ABRIR'),
        7 => c.language == languageEn
            ? _t('lang_en', 'INGLÊS')
            : _t('lang_pt', 'PORTUGUÊS'),
        8 => c.muted ? _t('no', 'NÃO') : _t('yes', 'SIM'),
        12 => normalizeScreenMode(c.screenMode) == screenModeWide
            ? _t('opt_wide', 'AMPLA')
            : _t('opt_default', 'PADRÃO'),
        13 => c.testModeOption ? _t('yes', 'SIM') : _t('no', 'NÃO'),
        14 => c.shinyEnabled ? _t('yes', 'SIM') : _t('no', 'NÃO'),
        _ => '',
      };

  String get _help => switch (_cursor) {
        0 => _t('help_text', 'Velocidade das falas.'),
        1 => _t('help_animations', 'Efeitos de batalha.'),
        2 => _t('help_palette', 'Cores GBC ou GB.'),
        3 => _t('help_controls', 'D-Pad na tela.'),
        4 => _t('help_dpad', 'Repetição do D-Pad.'),
        5 => _t('help_keys', 'Remapear teclas.'),
        6 => _t('help_access', 'Contraste e fonte.'),
        7 => _t('help_language', 'Idioma da interface.'),
        8 => _t('help_sound', 'Liga/desliga áudio.'),
        9 => _t('help_volume', 'Volume geral.'),
        10 => _t('help_music', 'Volume da música.'),
        11 => _t('help_effects', 'Volume dos efeitos.'),
        12 => _t('help_screen', 'PADRÃO mantém 160x144; AMPLA revela mais.'),
        13 => _t('help_test_mode', 'Libera ferramentas de QA no menu.'),
        14 => _t('help_shiny', 'Variante brilhante rara (1/512).'),
        _ => _t('help_back', 'Sair das opções.'),
      };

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
        _t('access_daynight', 'DIA/NOITE'),
        _t('access_weather', 'CLIMA'),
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
        4 => c.dayNightEnabled ? _t('yes', 'SIM') : _t('no', 'NÃO'),
        5 => c.dynamicWeatherEnabled ? _t('yes', 'SIM') : _t('no', 'NÃO'),
        _ => '',
      };

  String get _accessHelp => switch (_cursor) {
        0 => _t('access_help_contrast', 'Preto/branco mais fortes.'),
        1 => _t('access_help_font', 'Tamanho do texto da interface.'),
        2 => _t('access_help_flashes', 'Limita flashes e inversões.'),
        3 => _t('access_help_vibration', 'Vibração leve nos botões.'),
        4 => _t('access_help_daynight', 'Alterna o ciclo de dia e noite.'),
        5 => _t('access_help_weather', 'Ativa chuva e clima nos mapas.'),
        _ => _t('access_help_back', 'Volta às opções.'),
      };

  @override
  Widget build(BuildContext context) => switch (_page) {
        _Page.options => _optionsBox(),
        _Page.keys => _keysBox(),
        _Page.access => _accessBox(),
      };

  Widget _optionsBox() {
    return GbBox(
      padding: const EdgeInsets.fromLTRB(4, 3, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(_t('opt_title', 'OPÇÕES'), style: Gb.text(size: 9)),
            const Spacer(),
            Text(_t('opt_change', 'A ALTERA'),
                style: Gb.text(size: 5.5, color: Gb.mid)),
          ]),
          const SizedBox(height: 1),
          for (var i = 0; i < _labels.length; i++)
            if (i >= 9 && i <= 11)
              VolumeRow(
                label: _labels[i],
                selected: i == _cursor,
                value: switch (i) {
                  9 => c.masterStep / 8,
                  10 => c.bgmStep / 8,
                  _ => c.sfxStep / 8,
                },
                height: _height,
                onTap: () {
                  setState(() => _cursor = i);
                  _adjust(1);
                },
              )
            else
              _valueRow(i, _labels[i], _value(i), opensPage: i == 5 || i == 6),
          const Spacer(),
          Text(_help, style: Gb.text(size: 6.5, color: Gb.mid)),
          const SizedBox(height: 1),
          Text(_t('opt_footer', 'B VOLTA  < > AJUSTA'),
              style: Gb.text(size: 5.5, color: Gb.mid)),
        ],
      ),
    );
  }

  Widget _keysBox() {
    return GbBox(
      padding: const EdgeInsets.fromLTRB(4, 3, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(_t('keys_title', 'TECLAS'), style: Gb.text(size: 9)),
            const Spacer(),
            Text(_t('keys_change', 'A TROCA'),
                style: Gb.text(size: 5.5, color: Gb.mid)),
          ]),
          const SizedBox(height: 1),
          for (var i = 0; i < _keyLabels.length; i++)
            _valueRow(i, _keyLabels[i], _keyValue(i)),
          const Spacer(),
          Text(_keyHelp,
              style: Gb.text(size: 6.5, color: _capturing ? Gb.ink : Gb.mid)),
          const SizedBox(height: 1),
          Text(
              _capturing
                  ? _t('keys_cancel', 'ESC CANCELA')
                  : _t('opt_back_footer', 'B VOLTA'),
              style: Gb.text(size: 5.5, color: Gb.mid)),
        ],
      ),
    );
  }

  Widget _accessBox() {
    return GbBox(
      padding: const EdgeInsets.fromLTRB(4, 3, 4, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Text(_t('access_title', 'ACESSO'), style: Gb.text(size: 9)),
            const Spacer(),
            Text(_t('opt_change', 'A ALTERA'),
                style: Gb.text(size: 5.5, color: Gb.mid)),
          ]),
          const SizedBox(height: 1),
          for (var i = 0; i < _accessLabels.length; i++)
            _valueRow(i, _accessLabels[i], _accessValue(i)),
          const Spacer(),
          Text(_accessHelp, style: Gb.text(size: 6.5, color: Gb.mid)),
          const SizedBox(height: 1),
          Text(_t('opt_footer', 'B VOLTA  < > AJUSTA'),
              style: Gb.text(size: 5.5, color: Gb.mid)),
        ],
      ),
    );
  }

  Widget _valueRow(
    int i,
    String label,
    String value, {
    bool opensPage = false,
  }) {
    final selected = i == _cursor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_capturing) return;
        setState(() => _cursor = i);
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
      child: Container(
        height: _height,
        color: selected ? Gb.shade : null,
        child: Row(children: [
          SizedBox(
            width: 8,
            child: selected ? const PixelCursor(size: 7) : null,
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(label, style: Gb.text(size: 6.8)),
            ),
          ),
          if (value.isNotEmpty)
            Text(value, style: Gb.text(size: 6.8, color: Gb.mid)),
        ]),
      ),
    );
  }
}
