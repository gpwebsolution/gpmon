/// Tela de batalha: reproduz os eventos do [Battle] e oferece o menu de ações.
library;
import 'dart:math';
import 'package:flutter/material.dart';
import '../game/battle.dart';
import '../game/controller.dart';
import '../game/data.dart';
import '../game/input.dart';
import 'gb.dart';

enum _Phase { busy, main, moves, bag, team, forced, bagTarget }

class _Disp {
  String name = '';
  int level = 1;
  double hp = 0;
  int maxHp = 1;
  String species = '';
  bool visible = false;
  int xp = 0;
  Status status = Status.none;
}

class BattleOverlay extends StatefulWidget {
  final GameController ctrl;
  final Battle battle;
  const BattleOverlay({super.key, required this.ctrl, required this.battle});

  @override
  State<BattleOverlay> createState() => _BattleOverlayState();
}

class _BattleOverlayState extends State<BattleOverlay> {
  final _Disp _pe = _Disp(); // inimigo
  final _Disp _pp = _Disp(); // jogador
  _Phase _phase = _Phase.busy;
  int _cursor = 0;
  String _text = '';
  bool _ballShown = false;
  double _ballAngle = 0;
  bool _skip = false;
  bool _needSwitch = false;
  BattleResult? _pendingEnd;

  Battle get b => widget.battle;

  @override
  void initState() {
    super.initState();
    widget.ctrl.input.push(_onBtn);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _play(b.start());
    });
  }

  @override
  void dispose() {
    widget.ctrl.input.remove(_onBtn);
    super.dispose();
  }

  // ------------------------------------------------------------ reprodução
  Future<void> _play(List<BattleEvent> evs) async {
    if (!mounted) return;
    setState(() => _phase = _Phase.busy);
    for (final e in evs) {
      if (!mounted) return;
      await _apply(e);
    }
    if (!mounted) return;
    if (_pendingEnd != null) {
      await _wait(450);
      if (mounted) widget.ctrl.finishBattle(_pendingEnd!);
      return;
    }
    if (_needSwitch) {
      _needSwitch = false;
      final first = b.playerTeam.indexWhere((c) => !c.fainted);
      setState(() {
        _phase = _Phase.forced;
        _cursor = max(0, first);
        _text = 'Escolha a próxima criatura.';
      });
      return;
    }
    setState(() {
      _phase = _Phase.main;
      _cursor = 0;
      _text = 'O que ${b.player.name} vai fazer?';
    });
  }

  _Disp _disp(Side? s) => s == Side.player ? _pp : _pe;

  Future<void> _apply(BattleEvent e) async {
    switch (e.kind) {
      case EvKind.msg:
        await _say(e.text);
      case EvKind.useMove:
        break;
      case EvKind.hp:
        await _animateHp(e);
      case EvKind.crit:
      case EvKind.miss:
        break;
      case EvKind.statusChange:
        setState(() => _disp(e.side).status = e.status);
      case EvKind.statChange:
        break;
      case EvKind.faint:
        setState(() => _disp(e.side).visible = false);
        await _wait(450);
      case EvKind.sendOut:
        final d = _disp(e.side);
        setState(() {
          d
            ..name = e.name
            ..level = e.level
            ..species = e.species
            ..hp = e.hp.toDouble()
            ..maxHp = e.maxHp
            ..xp = e.value
            ..status = e.status
            ..visible = true;
        });
        await _wait(350);
      case EvKind.xp:
        setState(() => _pp.xp = e.value);
        await _wait(250);
      case EvKind.levelUp:
        setState(() {
          _pp
            ..name = e.name
            ..level = e.level
            ..species = e.species
            ..hp = e.hp.toDouble()
            ..maxHp = e.maxHp
            ..xp = e.value
            ..status = e.status;
        });
        await _wait(300);
      case EvKind.shake:
        await _shake(e);
      case EvKind.ballThrow:
        setState(() {
          _ballShown = true;
          _pe.visible = false;
        });
      case EvKind.ballBreak:
        setState(() {
          _ballShown = false;
          _pe.visible = true;
        });
      case EvKind.caught:
        setState(() => _ballShown = true);
      case EvKind.needSwitch:
        _needSwitch = true;
      case EvKind.end:
        _pendingEnd = e.result;
    }
  }

  Future<void> _say(String t) async {
    for (var i = 1; i <= t.length; i++) {
      if (!mounted) return;
      if (_skip) {
        _skip = false;
        break;
      }
      setState(() => _text = t.substring(0, i));
      await Future<void>.delayed(const Duration(milliseconds: 22));
    }
    if (!mounted) return;
    setState(() => _text = t);
    await _wait(650);
  }

  Future<void> _wait(int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (mounted && DateTime.now().isBefore(end)) {
      if (_skip) {
        _skip = false;
        return;
      }
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
  }

  Future<void> _animateHp(BattleEvent e) async {
    final d = _disp(e.side);
    final start = d.hp;
    final target = e.hp.toDouble();
    if (target < start) {
      for (var i = 0; i < 3; i++) {
        if (!mounted) return;
        setState(() => d.visible = false);
        await Future<void>.delayed(const Duration(milliseconds: 55));
        if (!mounted) return;
        setState(() => d.visible = true);
        await Future<void>.delayed(const Duration(milliseconds: 55));
      }
    }
    d.maxHp = e.maxHp;
    const steps = 20;
    for (var i = 1; i <= steps; i++) {
      if (!mounted) return;
      setState(() => d.hp = start + (target - start) * i / steps);
      await Future<void>.delayed(const Duration(milliseconds: 24));
    }
    await _wait(250);
  }

  Future<void> _shake(BattleEvent e) async {
    setState(() {
      _pe.visible = false;
      _ballShown = true;
      _ballAngle = 0;
    });
    await _wait(350);
    for (var i = 0; i < e.value; i++) {
      for (final a in const [-0.4, 0.4, 0.0]) {
        if (!mounted) return;
        setState(() => _ballAngle = a);
        await _wait(150);
      }
      await _wait(250);
    }
    if (!e.ok && mounted) {
      setState(() {
        _ballShown = false;
        _pe.visible = true;
      });
    }
  }

  // ------------------------------------------------------------ entrada
  void _onBtn(Btn btn) {
    switch (_phase) {
      case _Phase.busy:
        if (btn == Btn.a || btn == Btn.b) _skip = true;
      case _Phase.main:
        _grid(btn, 4);
        if (btn == Btn.a) _selectMain();
      case _Phase.moves:
        _grid(btn, max(1, b.player.moves.length));
        if (btn == Btn.b) _toMain();
        if (btn == Btn.a) _selectMove();
      case _Phase.bag:
        _list(btn, 3);
        if (btn == Btn.b) _toMain();
        if (btn == Btn.a) _selectBag();
      case _Phase.team:
      case _Phase.forced:
      case _Phase.bagTarget:
        _list(btn, b.playerTeam.length);
        if (btn == Btn.b && _phase == _Phase.team) _toMain();
        if (btn == Btn.b && _phase == _Phase.bagTarget) {
          setState(() {
            _phase = _Phase.bag;
            _cursor = 0;
          });
        }
        if (btn == Btn.a) _selectTeam();
    }
  }

  void _tap(int i) {
    setState(() => _cursor = i);
    _onBtn(Btn.a);
  }

  void _grid(Btn btn, int n) {
    setState(() {
      var c = _cursor;
      if (btn == Btn.left && c % 2 == 1) c--;
      if (btn == Btn.right && c % 2 == 0 && c + 1 < n) c++;
      if (btn == Btn.up && c >= 2) c -= 2;
      if (btn == Btn.down && c + 2 < n) c += 2;
      _cursor = c;
    });
  }

  void _list(Btn btn, int n) {
    if (n <= 0) return;
    setState(() {
      if (btn == Btn.up) _cursor = (_cursor - 1 + n) % n;
      if (btn == Btn.down) _cursor = (_cursor + 1) % n;
    });
  }

  void _toMain() => setState(() {
        _phase = _Phase.main;
        _cursor = 0;
        _text = 'O que ${b.player.name} vai fazer?';
      });

  void _selectMain() {
    switch (_cursor) {
      case 0:
        setState(() {
          _phase = _Phase.moves;
          _cursor = 0;
        });
      case 1:
        setState(() {
          _phase = _Phase.bag;
          _cursor = 0;
          _text = '';
        });
      case 2:
        setState(() {
          _phase = _Phase.team;
          _cursor = b.playerIdx;
          _text = 'Escolha uma criatura.';
        });
      case 3:
        _play(b.run());
    }
  }

  void _selectMove() {
    final moves = b.player.moves;
    if (moves.isEmpty || moves.every((m) => m.pp <= 0)) {
      _play(b.fight(-1));
      return;
    }
    if (_cursor >= moves.length) return;
    if (moves[_cursor].pp <= 0) {
      setState(() => _text = 'Sem PP para esse golpe!');
      return;
    }
    _play(b.fight(_cursor));
  }

  void _selectBag() {
    switch (_cursor) {
      case 0:
        if (b.state.itemCount('potion') <= 0) {
          setState(() => _text = 'Você não tem Poções!');
          return;
        }
        setState(() {
          _phase = _Phase.bagTarget;
          _cursor = b.playerIdx;
          _text = 'Usar Poção em quem?';
        });
      case 1:
        _play(b.useBall());
      case 2:
        _toMain();
    }
  }

  void _selectTeam() {
    final i = _cursor;
    if (i < 0 || i >= b.playerTeam.length) return;
    final c = b.playerTeam[i];
    if (_phase == _Phase.bagTarget) {
      _play(b.usePotion(i));
      return;
    }
    if (c.fainted) {
      setState(() => _text = '${c.name} está sem energia!');
      return;
    }
    if (i == b.playerIdx) {
      setState(() => _text = '${c.name} já está em batalha!');
      return;
    }
    if (_phase == _Phase.forced) {
      _play(b.forceSwitch(i));
    } else {
      _play(b.switchTo(i));
    }
  }

  // ------------------------------------------------------------ interface
  @override
  Widget build(BuildContext context) {
    final showTeam = _phase == _Phase.team ||
        _phase == _Phase.forced ||
        _phase == _Phase.bagTarget;
    return GbScaled(
      child: Container(
        color: Gb.bg,
        child: Stack(children: [
          Positioned(
            left: 0,
            top: 0,
            width: Gb.screenW,
            height: 98,
            child: Image.asset(
              'assets/images/battle_bg.png',
              width: Gb.screenW,
              height: 98,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.none,
            ),
          ),
          // inimigo
          Positioned(left: 4, top: 6, width: 84, child: _infoBox(_pe, player: false)),
          Positioned(
            left: 92,
            top: 2,
            width: 64,
            height: 64,
            child: _spriteOrBall(),
          ),
          // jogador
          Positioned(
            left: 6,
            top: 33,
            width: 64,
            height: 64,
            child: _pp.visible && _pp.species.isNotEmpty
                ? PixelImage(Data.species[_pp.species]!.backAsset, size: 64)
                : const SizedBox.shrink(),
          ),
          Positioned(left: 72, top: 64, width: 86, child: _infoBox(_pp, player: true)),
          // caixa inferior
          Positioned(left: 0, right: 0, top: 98, bottom: 0, child: _bottom()),
          if (showTeam) Positioned(left: 0, right: 0, top: 0, height: 98, child: _teamPanel()),
        ]),
      ),
    );
  }

  Widget _spriteOrBall() {
    if (_ballShown) {
      return Center(
        child: Transform.rotate(
          angle: _ballAngle,
          child: const PixelImage('assets/images/ball.png', size: 24),
        ),
      );
    }
    if (_pe.visible && _pe.species.isNotEmpty) {
      return PixelImage(Data.species[_pe.species]!.frontAsset, size: 64);
    }
    return const SizedBox.shrink();
  }

  Widget _infoBox(_Disp d, {required bool player}) {
    if (d.species.isEmpty) return const SizedBox.shrink();
    return GbBox(
      padding: const EdgeInsets.fromLTRB(4, 2, 4, 2),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Flexible(child: Text(d.name.toUpperCase(), maxLines: 1, style: Gb.text(size: 7.5))),
          Text('Nv${d.level}', style: Gb.text(size: 7.5)),
        ]),
        if (d.status != Status.none)
          Text(d.status.short,
              style: Gb.text(size: 6, color: const Color(0xFFC04070))),
        const SizedBox(height: 1),
        HpBar(fraction: d.maxHp == 0 ? 0 : d.hp / d.maxHp, width: player ? 60 : 56),
        if (player) ...[
          Text('${d.hp.round()}/${d.maxHp}', style: Gb.text(size: 7)),
          XpBar(percent: d.xp, width: 60),
        ],
      ]),
    );
  }

  Widget _bottom() {
    final move = (_phase == _Phase.moves && _cursor < b.player.moves.length)
        ? b.player.moves[_cursor]
        : null;
    return GbBox(
      padding: const EdgeInsets.all(4),
      child: switch (_phase) {
        _Phase.main => Row(children: [
            Expanded(child: Text(_text, style: Gb.text(size: 8))),
            SizedBox(
              width: 74,
              child: Wrap(children: [
                for (var i = 0; i < 4; i++)
                  SizedBox(
                    width: 37,
                    child: MenuRow(
                      label: const ['LUTAR', 'MOCHILA', 'CRIATURA', 'FUGIR'][i],
                      selected: i == _cursor,
                      height: 18,
                      onTap: () => _tap(i),
                    ),
                  ),
              ]),
            ),
          ]),
        _Phase.moves => Row(children: [
            SizedBox(
              width: 52,
              child: move == null
                  ? const SizedBox.shrink()
                  : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('PP ${move.pp}/${move.move.pp}', style: Gb.text(size: 7.5)),
                      Text(move.move.type.label, style: Gb.text(size: 7, color: move.move.type.color)),
                      Text('PWR ${move.move.power}', style: Gb.text(size: 7)),
                    ]),
            ),
            Expanded(
              child: b.player.moves.isEmpty
                  ? MenuRow(label: 'ESFORÇO', selected: true, onTap: () => _tap(0))
                  : Column(children: [
                      for (var i = 0; i < b.player.moves.length; i++)
                        MenuRow(
                          label: b.player.moves[i].move.name,
                          selected: i == _cursor,
                          enabled: b.player.moves[i].pp > 0,
                          height: 9,
                          onTap: () => _tap(i),
                        ),
                    ]),
            ),
          ]),
        _Phase.bag => Row(children: [
            Expanded(child: Text(_text, style: Gb.text(size: 8))),
            SizedBox(
              width: 88,
              child: Column(children: [
                MenuRow(
                    label: 'POÇÃO x${b.state.itemCount('potion')}',
                    selected: _cursor == 0,
                    height: 12,
                    onTap: () => _tap(0)),
                MenuRow(
                    label: 'ESFERA x${b.state.itemCount('ball')}',
                    selected: _cursor == 1,
                    height: 12,
                    onTap: () => _tap(1)),
                MenuRow(label: 'VOLTAR', selected: _cursor == 2, height: 12, onTap: () => _tap(2)),
              ]),
            ),
          ]),
        _ => Text(_text, style: Gb.text(size: 8.5)),
      },
    );
  }

  Widget _teamPanel() {
    return GbBox(
      color: Gb.bg,
      padding: const EdgeInsets.all(3),
      child: Column(children: [
        for (var i = 0; i < b.playerTeam.length; i++) _teamRow(i),
      ]),
    );
  }

  Widget _teamRow(int i) {
    final c = b.playerTeam[i];
    final sel = i == _cursor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tap(i),
      child: Container(
        height: 14,
        color: sel ? Gb.shade : null,
        child: Row(children: [
          SizedBox(width: 8, child: Text(sel ? '»' : '', style: Gb.text(size: 7))),
          PixelImage(c.species.frontAsset, size: 13),
          const SizedBox(width: 3),
          Expanded(
            child: Text(creatureLine(c),
                maxLines: 1, style: Gb.text(size: 7.5, color: c.fainted ? Gb.mid : Gb.ink)),
          ),
          HpBar(fraction: c.hp / c.maxHp, width: 28),
          const SizedBox(width: 3),
          SizedBox(
            width: 30,
            child: Text('${c.hp}/${c.maxHp}', textAlign: TextAlign.right, style: Gb.text(size: 6.5)),
          ),
        ]),
      ),
    );
  }
}
