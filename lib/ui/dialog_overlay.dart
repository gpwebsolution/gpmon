/// Caixa de diálogo estilo Game Boy: texto letra por letra + escolhas.
library;

import 'dart:async';
import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/input.dart';
import 'fx/timings.dart';
import 'gb.dart';
import 'trade_animation.dart';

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

  String get _text => widget.req.pages[_page];
  bool get _typing => _shown < _text.length;
  bool get _lastPage => _page >= widget.req.pages.length - 1;
  bool get _choosing => widget.req.choices.isNotEmpty && _lastPage && !_typing;

  @override
  void initState() {
    super.initState();
    widget.ctrl.input.push(_onBtn);
    _blinkTimer = Timer.periodic(const Duration(milliseconds: 400), (_) {
      if (mounted) setState(() => _blink = !_blink);
    });
    _startPage();
  }

  @override
  void dispose() {
    widget.ctrl.input.remove(_onBtn);
    _typeTimer?.cancel();
    _blinkTimer?.cancel();
    super.dispose();
  }

  void _startPage() {
    _shown = 0;
    _typeTimer?.cancel();
    final delay = FxTimings.textTypeDelay(
      widget.ctrl.state.options['textSpeed'] as String?,
    );
    _typeTimer = Timer.periodic(delay, (t) {
      if (!mounted) return;
      if (_shown >= _text.length) {
        t.cancel();
        return;
      }
      setState(() => _shown++);
    });
  }

  void _onBtn(Btn b) {
    if (_choosing) {
      final n = widget.req.choices.length;
      if (b == Btn.up) {
        AudioService.instance.sfx('sfx_cursor');
        setState(() => _cursor = (_cursor - 1 + n) % n);
      }
      if (b == Btn.down) {
        AudioService.instance.sfx('sfx_cursor');
        setState(() => _cursor = (_cursor + 1) % n);
      }
      if (b == Btn.a) {
        AudioService.instance.sfx('sfx_select');
        widget.ctrl.closeDialog(_cursor);
      }
      return;
    }
    if (b != Btn.a && b != Btn.b) return;
    AudioService.instance.sfx(b == Btn.a ? 'sfx_select' : 'sfx_cancel');
    if (_typing) {
      _typeTimer?.cancel();
      setState(() => _shown = _text.length);
      return;
    }
    if (!_lastPage) {
      setState(() => _page++);
      _startPage();
      return;
    }
    if (widget.req.choices.isEmpty) widget.ctrl.closeDialog(0);
  }

  @override
  Widget build(BuildContext context) {
    final choices = widget.req.choices;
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
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 46,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _onBtn(Btn.a),
            child: GbBox(
              padding: const EdgeInsets.fromLTRB(6, 5, 6, 3),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (widget.req.iconAsset != null) ...[
                  PixelImage(widget.req.iconAsset!, size: 18),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Stack(children: [
                    Text(_text.substring(0, _shown.clamp(0, _text.length)),
                        style: Gb.text(size: 8.5)),
                    if (!_typing && !_choosing)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child:
                            Text(_blink ? 'v' : ' ', style: Gb.text(size: 8)),
                      ),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        if (_choosing)
          Positioned(
            right: 0,
            bottom: 46,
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
          ),
      ]),
    );
  }
}
