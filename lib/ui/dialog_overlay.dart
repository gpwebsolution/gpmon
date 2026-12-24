/// Caixa de diálogo idêntica à do Pokémon Red: caixa 20x6 tiles (160x48 px)
/// no rodapé, texto em 18 colunas x 2 linhas, seta ▼ piscando e menu SIM/NÃO.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/crash_log.dart';
import '../game/input.dart';
import 'dialog_text.dart';
import 'fx/timings.dart';
import 'gb.dart';
import 'text_box_border.dart';
import 'trade_animation.dart';
import 'fx/creature_sprite.dart';
import 'fx/red_font.dart';

class DialogOverlay extends StatefulWidget {
  final GameController ctrl;
  final DialogRequest req;
  const DialogOverlay({super.key, required this.ctrl, required this.req});

  @override
  State<DialogOverlay> createState() => _DialogOverlayState();
}

class _DialogOverlayState extends State<DialogOverlay> {
  int _page = 0;
  int _shown = 0;
  int _cursor = 0;
  bool _blink = true;
  Timer? _typeTimer;
  Timer? _blinkTimer;
  bool _closing = false;
  List<DialogPage> _layout = const [];

  List<String> get _rawPages => widget.req.pages;
  int get _safePage => _layout.isEmpty ? 0 : _page.clamp(0, _layout.length - 1);
  DialogPage get _current =>
      _layout.isEmpty ? const DialogPage(['']) : _layout[_safePage];
  String get _text => _current.text;
  bool get _typing => _shown < _text.length;
  bool get _lastPage => _layout.isEmpty || _safePage >= _layout.length - 1;
  bool get _choosing => widget.req.choices.isNotEmpty && _lastPage && !_typing;

  // Prepara páginas, cursor e efeito de digitação.
  @override
  void initState() {
    super.initState();
    widget.ctrl.input.push(_onBtn);
    _layout = DialogText.paginate(_rawPages);
    if (_layout.isEmpty) {
      _scheduleClose();
      return;
    }
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 400), (_) {
      if (mounted) setState(() => _blink = !_blink);
    });
    _startPage();
  }

  @override
  void didUpdateWidget(covariant DialogOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.req != widget.req) {
      _typeTimer?.cancel();
      _page = 0;
      _shown = 0;
      _cursor = 0;
      _closing = false;
      _layout = DialogText.paginate(_rawPages);
      if (_layout.isEmpty) {
        _scheduleClose();
      } else {
        _startPage();
      }
    }
  }

  @override
  void dispose() {
    widget.ctrl.input.remove(_onBtn);
    _typeTimer?.cancel();
    _blinkTimer?.cancel();
    super.dispose();
  }

  void _scheduleClose() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _closeSafely());
  }

  void _closeSafely() {
    if (!mounted || _closing) return;
    _closing = true;
    _typeTimer?.cancel();
    try {
      widget.ctrl.closeDialog(0);
    } catch (e, st) {
      unawaited(CrashLog.note('Falha ao fechar diálogo: $e', stack: st));
      _closing = false;
    }
  }

  // Escreve o texto letra por letra na velocidade escolhida.
  void _startPage() {
    _shown = 0;
    _typeTimer?.cancel();
    if (_layout.isEmpty) {
      _scheduleClose();
      return;
    }
    final delay = FxTimings.textTypeDelay(
      widget.ctrl.state.options['textSpeed'] as String?,
    );
    _typeTimer = Timer.periodic(delay, (t) {
      if (!mounted) return;
      try {
        if (_shown >= _text.length) {
          t.cancel();
          return;
        }
        setState(() => _shown++);
      } catch (e, st) {
        t.cancel();
        unawaited(CrashLog.note('Erro ao digitar diálogo: $e', stack: st));
        _closeSafely();
      }
    });
  }

  // Avança páginas e escolhe opções do menu.
  void _onBtn(Btn b) {
    if (_layout.isEmpty) {
      _closeSafely();
      return;
    }
    if (widget.ctrl.dialogLocked) return;
    try {
      if (_choosing) {
        final n = widget.req.choices.length;
        if (b == Btn.up) {
          AudioService.instance.sfx('sfx_cursor');
          setState(() {
            _cursor =
                n == 2 ? (_cursor - 1).clamp(0, n - 1) : (_cursor - 1 + n) % n;
          });
        }
        if (b == Btn.down) {
          AudioService.instance.sfx('sfx_cursor');
          setState(() {
            _cursor =
                n == 2 ? (_cursor + 1).clamp(0, n - 1) : (_cursor + 1) % n;
          });
        }
        if (b == Btn.a) {
          AudioService.instance.sfx('sfx_select');
          widget.ctrl.closeDialog(_cursor);
        }
        if (b == Btn.b) {
          AudioService.instance.sfx('sfx_select');
          widget.ctrl.closeDialog(widget.req.backChoice);
        }
        return;
      }
      if (b != Btn.a && b != Btn.b) return;
      AudioService.instance.sfx('sfx_select');
      if (_typing) {
        _typeTimer?.cancel();
        setState(() => _shown = _text.length);
        return;
      }
      if (!_lastPage) {
        setState(() => _page = _safePage + 1);
        _startPage();
        return;
      }
      if (widget.req.choices.isEmpty) widget.ctrl.closeDialog(0);
    } catch (e, st) {
      unawaited(CrashLog.note('Erro ao avançar diálogo: $e', stack: st));
      _closeSafely();
    }
  }

  // Separa o texto digitado em duas linhas visíveis.
  List<String> _visibleLines() {
    final shown = _shown.clamp(0, _text.length);
    final parts = _text.substring(0, shown).split('\n');
    return [
      parts.isNotEmpty ? parts[0] : '',
      parts.length > 1 ? parts[1] : '',
    ];
  }

  Widget _line(String text, Key key, double top) {
    return Positioned(
      left: 8,
      top: top,
      width: 144,
      height: 8,
      child: SizedBox(
        key: key,
        width: 144,
        height: 8,
        child: RedText(text, style: Gb.text(size: 8)),
      ),
    );
  }

  // Desenha a caixa de diálogo no rodapé da tela.
  Widget _dialogBox() {
    final lines = _visibleLines();
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 48,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onBtn(Btn.a),
        child: RedTextBoxBorder(
          key: const Key('dialog-box'),
          tilesW: 20,
          tilesH: 6,
          child: Stack(children: [
            _line(lines[0], const Key('dialog-line-1'), 16),
            _line(lines[1], const Key('dialog-line-2'), 32),
            if (!_typing && !_choosing)
              Positioned(
                left: 144,
                top: 32,
                width: 8,
                height: 8,
                child: SizedBox(
                  key: const Key('dialog-arrow'),
                  width: 8,
                  height: 8,
                  child: RedText(_blink ? '▼' : ' ', style: Gb.text(size: 8)),
                ),
              ),
          ]),
        ),
      ),
    );
  }

  // Desenha o menu SIM/NÃO em duas opções.
  Widget _twoOptionMenu() {
    final choices = widget.req.choices;
    return Positioned(
      left: 112,
      top: 56,
      width: 48,
      height: 40,
      child: RedTextBoxBorder(
        key: const Key('choice-box'),
        tilesW: 6,
        tilesH: 5,
        child: Stack(children: [
          for (var i = 0; i < 2; i++) ...[
            Positioned(
              left: 8,
              top: 8 + i * 16.0,
              width: 8,
              height: 8,
              child: RedText(i == _cursor ? '▶' : ' ', style: Gb.text(size: 8)),
            ),
            Positioned(
              left: 16,
              top: 8 + i * 16.0,
              width: 24,
              height: 8,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  AudioService.instance.sfx('sfx_select');
                  setState(() => _cursor = i);
                  widget.ctrl.closeDialog(i);
                },
                child: RedText(choices[i], style: Gb.text(size: 8)),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _choiceList() {
    final choices = widget.req.choices;
    return Positioned(
      right: 0,
      bottom: 48,
      child: GbBox(
        padding: const EdgeInsets.fromLTRB(2, 3, 6, 3),
        child: IntrinsicWidth(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < choices.length; i++)
              MenuRow(
                label: choices[i],
                selected: i == _cursor,
                onTap: () {
                  AudioService.instance.sfx('sfx_select');
                  setState(() => _cursor = i);
                  widget.ctrl.closeDialog(i);
                },
              ),
          ]),
        ),
      ),
    );
  }

  @override
  // Monta diálogo, retrato e escolhas sobrepostos.
  Widget build(BuildContext context) {
    final choices = widget.req.choices;
    final useRedOptions =
        choices.length == 2 && choices.every((c) => c.length <= 3);
    return GbScaled(
      child: Stack(children: [
        if (widget.req.tradeGive != null && widget.req.tradeReceive != null)
          Positioned.fill(
            child: IgnorePointer(
              child: TradeAnimation(
                giveSpecies: widget.req.tradeGive!,
                receiveSpecies: widget.req.tradeReceive!,
              ),
            ),
          ),
        _dialogBox(),
        if (widget.req.portraitAsset case final portrait?)
          Positioned(
            left: 4,
            bottom: 48 + 2,
            child: GbBox(
              padding: const EdgeInsets.all(2),
              child: CreatureSprite(
                asset: portrait,
                size: 48,
              ),
            ),
          ),
        if (_choosing) useRedOptions ? _twoOptionMenu() : _choiceList(),
      ]),
    );
  }
}
