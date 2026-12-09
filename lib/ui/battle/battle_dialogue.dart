part of '../battle_overlay.dart';

extension _BattleDialogue on _BattleOverlayState {
  Future<void> _forgetMove(BattleEvent e) async {
    final move = b.pendingLearnMove;
    if (move == null) return;
    final done = Completer<String>();
    _forget = done;
    if (mounted) {
      _setState(() {
        _phase = _Phase.forget;
        _cursor = 0;
        _text = Data.format(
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
            _setState(() => _text = t.substring(0, end));
          },
        ))
        .play();
    if (!mounted) return;
    _setState(() => _text = t);
    await _wait(FxTimings.messageHold);
  }

  Widget _dialogue(String text,
      {required int cols, ValueListenable<bool>? arrow}) {
    final lines = _wrapLines(text, cols, 2);
    return Semantics(
      key: const Key('battle-dialogue'),
      container: true,
      label: text,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final line in lines) PixelText(line),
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

  List<String> _wrapLines(String text, int cols, int maxLines) {
    final words = text.trim().split(RegExp(r'\s+'));
    final lines = <String>[];
    var line = '';
    for (final word in words) {
      if (word.isEmpty) continue;
      final candidate = line.isEmpty ? word : '$line $word';
      if (candidate.length <= cols) {
        line = candidate;
      } else {
        if (line.isNotEmpty) lines.add(line);
        line = word.length > cols ? word.substring(0, cols) : word;
        if (lines.length == maxLines) break;
      }
    }
    if (line.isNotEmpty && lines.length < maxLines) lines.add(line);
    return lines;
  }
}
