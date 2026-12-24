/// Caça-níqueis nativo do Game Corner, com apostas de 1 a 3 moedas.
library;

import 'dart:math';
import 'package:flutter/material.dart';
import '../game/audio.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import '../game/world_game.dart'
    show
        slotMatchedSymbol,
        slotReward,
        slotSymbolName,
        slotWheel1,
        slotWheel2,
        slotWheel3;
import 'fx/native_sheet.dart';
import 'fx/palette.dart';
import 'fx/palette_image.dart';
import 'fx/phase5_palettes.dart';
import 'gb.dart';
import 'fx/red_font.dart';

class SlotsOverlay extends StatefulWidget {
  final GameController ctrl;
  const SlotsOverlay({super.key, required this.ctrl});

  @override
  State<SlotsOverlay> createState() => _SlotsOverlayState();
}

class _SlotsOverlayState extends State<SlotsOverlay>
    with SingleTickerProviderStateMixin {
  final Random _rng = Random();
  late final AnimationController _anim;
  int _betIndex = 0; // 0 = x3, 1 = x2, 2 = x1 (ordem do Red)
  int _target1 = 0, _target2 = 0, _target3 = 0;
  bool _spinning = false;
  bool _done = false;
  int _payout = 0;
  String? _symbol;
  bool _flash = false;
  bool _noCoins = false;
  int _flashTicks = 0;
  int _lastStopped = 0;

  GameController get c => widget.ctrl;
  int get _bet => 3 - _betIndex;
  List<Color> get _slot1 => Phase5Palettes.slots1;
  List<Color> get _slot2 => Phase5Palettes.slots2;
  List<Color> get _slot3 => Phase5Palettes.slots3;
  List<Color> get _slot4 => Phase5Palettes.slots4;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..addListener(_onTick);
    c.input.push(_onBtn);
  }

  @override
  void dispose() {
    c.input.remove(_onBtn);
    _anim.dispose();
    super.dispose();
  }

  // Trata os botões durante o giro e no menu.
  void _onBtn(Btn b) {
    if (_spinning) {
      if (b == Btn.a || b == Btn.b) {
        _anim.stop();
        _finishSpin();
      }
      return;
    }
    if (b == Btn.b) {
      AudioService.instance.sfx('sfx_cancel');
      c.closeSlots();
      return;
    }
    if (b == Btn.left || b == Btn.right) {
      AudioService.instance.sfx('sfx_cursor');
      setState(() {
        _betIndex = (_betIndex + 1) % 3;
        _noCoins = false;
      });
      return;
    }
    if (b == Btn.a) {
      _startSpin();
    }
  }

  // Verifica as moedas e inicia o giro dos rolos.
  void _startSpin() {
    if (c.state.coins < _bet) {
      AudioService.instance.sfx('sfx_menu_error');
      setState(() {
        _done = false;
        _noCoins = true;
        _payout = 0;
        _symbol = null;
      });
      return;
    }
    _noCoins = false;
    c.state.spendCoins(_bet);
    _target1 = _rng.nextInt(18);
    _target2 = _rng.nextInt(18);
    _target3 = _rng.nextInt(18);
    _symbol = slotMatchedSymbol(_target1, _target2, _target3);
    _payout = _symbol == null ? 0 : slotReward(_symbol!) * _bet;
    _spinning = true;
    _done = false;
    _lastStopped = 0;
    _flash = false;
    AudioService.instance.sfx('sfx_slots_spin');
    _anim.forward(from: 0);
    setState(() {});
    c.refresh();
  }

  void _onTick() {
    if (!_spinning) return;
    final t = _anim.value;
    final stops = [0.55, 0.78, 1.0];
    for (var i = 0; i < 3; i++) {
      if (t >= stops[i] && _lastStopped <= i) {
        _lastStopped = i + 1;
        AudioService.instance.sfx('sfx_slots_stop');
      }
    }
    if (t >= 1.0) {
      _finishSpin();
    } else {
      setState(() {});
    }
  }

  // Paga o prêmio e pisca a tela quando vence.
  void _finishSpin() {
    if (!_spinning) return;
    _spinning = false;
    _done = true;
    if (_payout > 0) {
      c.state.addCoins(_payout);
      AudioService.instance.sfx('sfx_slots_reward');
      _flash = true;
      _flashTicks = 10;
      Future.doWhile(() async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        if (!mounted) return false;
        _flashTicks--;
        if (_flashTicks <= 0) {
          setState(() => _flash = false);
          return false;
        }
        setState(() => _flash = !_flash);
        return true;
      });
    } else {
      AudioService.instance.sfx('sfx_menu_error');
    }
    setState(() {});
    c.refresh();
  }

  // Calcula qual símbolo aparece em cada rolo.
  int _visible(int wheel, int row, double t) {
    final len = switch (wheel) { 1 => 18, 2 => 18, _ => 18 };
    final target =
        switch (wheel) { 1 => _target1, 2 => _target2, _ => _target3 };
    final stop = switch (wheel) { 1 => 0.55, 2 => 0.78, _ => 1.0 };
    if (!_spinning || t >= stop) return (target + row - 1 + len) % len;
    final speed = switch (wheel) { 1 => 17, 2 => 21, _ => 25 };
    return ((t * speed * len).floor() + row - 1) % len;
  }

  String _symbolAt(int wheel, int row, double t) {
    final list =
        switch (wheel) { 1 => slotWheel1, 2 => slotWheel2, _ => slotWheel3 };
    return list[_visible(wheel, row, t) % list.length];
  }

  int _symbolCell(String sym) => switch (sym) {
        '7' => 0,
        'bar' => 1,
        'cherry' => 2,
        'fish' => 3,
        'bird' => 4,
        'mouse' => 5,
        _ => 0,
      };

  // Desenha três símbolos visíveis de um rolo.
  Widget _reel(int wheel, double t) {
    const xs = [48.0, 80.0, 112.0];
    final palette = switch (wheel) {
      1 => _slot2,
      2 => _slot3,
      _ => _slot4,
    };
    return Positioned(
      left: xs[wheel - 1],
      top: 40,
      width: 16,
      height: 48,
      child: ClipRect(
        child: Stack(children: [
          for (var row = 0; row < 3; row++)
            Positioned(
              top: row * 16,
              left: 0,
              child: NativeSheetImage(
                asset: 'assets/images/ui/slots_red_2.png',
                palette: palette,
                srcX: (_symbolCell(_symbolAt(wheel, row, t)) % 2) * 16.0,
                srcY: (_symbolCell(_symbolAt(wheel, row, t)) ~/ 2) * 16.0,
                srcW: 16,
                srcH: 16,
                width: 16,
                height: 16,
              ),
            ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = _anim.value;
    final prompt = _noCoins
        ? Data.string('slots_no_coins', 'MOEDAS INSUFICIENTES!')
        : _spinning
            ? Data.string('slots_spin', 'GIRANDO...')
            : _done
                ? (_payout > 0
                    ? Data.format(
                        'slots_win',
                        {
                          'symbol': slotSymbolName(_symbol ?? ''),
                          'bet': '$_bet',
                          'payout': '$_payout',
                        },
                        '${slotSymbolName(_symbol ?? '')} x$_bet! +$_payout',
                      )
                    : Data.string('slots_lose', 'NÃO FOI DESSA VEZ!'))
                : Data.string(
                    'slots_prompt',
                    'A: GIRAR  B: SAIR  ←→: APOSTA',
                  );
    return GbScaled(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onBtn(Btn.a),
        // Monta o fundo, rolos e textos da máquina.
        child: Stack(children: [
          Positioned.fill(
            child: PaletteImage(
              asset: 'assets/images/ui/slots_red_bg.png',
              width: 160,
              height: 144,
              palette: _slot1,
            ),
          ),
          _reel(1, t),
          _reel(2, t),
          _reel(3, t),
          if (_flash)
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: PaletteService.colorOf(
                    context,
                    const Color(0x33FFFFFF),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 8,
            right: 8,
            top: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                RedText(
                  '${Data.string('slots_credit_short', 'CRÉD.')} ${c.state.coins}',
                  style: Gb.text(size: 7),
                ),
                RedText(
                  '${Data.string('slots_bet', 'APOSTA')} x$_bet',
                  style: Gb.text(size: 7),
                ),
              ],
            ),
          ),
          Positioned(
            left: 4,
            right: 4,
            bottom: 5,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (_done && _payout > 0)
                RedText(
                  '${Data.string('slots_payout', 'PRÊMIO')} +$_payout',
                  style: Gb.text(size: 8, color: const Color(0xFFF8D038)),
                ),
              GbBox(
                padding: const EdgeInsets.fromLTRB(4, 3, 4, 3),
                child: SizedBox(
                  width: double.infinity,
                  child: RedText(
                    prompt,
                    textAlign: TextAlign.center,
                    style: Gb.text(size: 7),
                  ),
                ),
              ),
              if (_done)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: RedText(
                    c.state.coins < _bet
                        ? Data.string('slots_no_coins', 'MOEDAS INSUFICIENTES!')
                        : Data.string(
                            'slots_again',
                            'A: JOGAR DE NOVO  B: SAIR',
                          ),
                    style: Gb.text(size: 6, color: Gb.mid),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
