part of '../battle_overlay.dart';

extension _BattleDialogue on _BattleOverlayState {
  // Abre menu para escolher qual golpe será esquecido.
  Future<void> _forgetMove(BattleEvent e) async {
    final move = b.pendingLearnMove;
    if (move == null) return;
    final done = Completer<String>();
    _forget = done;
    if (mounted) {
      _setState(() {
        _phase = _Phase.forget;
        _cursor = 0;
        _text.value = Data.format(
          'battle_learn',
          {'name': e.name, 'move': move.name},
          '${e.name} quer aprender ${move.name}!',
        );
      });
    }
    final msg = await done.future;
    if (!mounted) return;
    _setState(() => _phase = _Phase.busy);
    if (msg.isNotEmpty) await _say(msg);
  }

  // Mostra texto letra por letra e espera o avanço.
  Future<void> _say(String t) async {
    if (!mounted) return;
    if (t.isEmpty) {
      await _wait(FxTimings.messageHold);
      return;
    }
    final perChar = FxTimings.textFramesPerChar(
      widget.ctrl.state.options['textSpeed'] as String?,
    );
    final total = max(1, t.length * perChar);
    await Timeline(_clock)
        .add(FxTracks.integer(
          total,
          from: 0,
          to: t.length,
          onUpdate: (n) {
            if (!mounted) return;
            final end = n.clamp(0, t.length);
            _text.value = t.substring(0, end);
          },
        ))
        .play();
    if (!mounted) return;
    _text.value = t;
    await _wait(FxTimings.messageHold);
  }

  // Desenha caixa de diálogo com quebra de linhas.
  Widget _dialogue(String text,
      {required int cols, int maxLines = 2, ValueListenable<bool>? arrow}) {
    final lines = RedFont.wrap(
      text,
      maxWidth: cols * 6.0,
      maxLines: maxLines,
    );
    return Semantics(
      key: const Key('battle-dialogue'),
      container: true,
      label: text,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final line in lines) RedText(line),
          if (arrow != null)
            Align(
              alignment: Alignment.bottomRight,
              child: _BlinkSprite(
                on: arrow,
                onName: 'hud_arrow_down_a',
                offName: 'hud_arrow_down_b',
              ),
            ),
        ],
      ),
    );
  }
}
