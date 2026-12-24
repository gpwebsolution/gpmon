part of '../battle_overlay.dart';

extension _BattleTeam on _BattleOverlayState {
  // Confirma troca, uso de item ou escolha forçada.
  void _selectTeam() {
    final i = _cursor;
    if (i < 0 || i >= b.playerTeam.length) return;
    final c = b.playerTeam[i];
    if (_phase == _Phase.bagTarget) {
      _play(b.useMedicine(i, _pendingItem));
      return;
    }
    if (c.fainted) {
      _setState(() => _text.value = Data.format(
            'battle_no_energy',
            {'name': c.name},
            '${c.name} está sem energia!',
          ));
      return;
    }
    if (i == b.playerIdx) {
      _setState(() => _text.value = Data.format(
            'battle_already_in',
            {'name': c.name},
            '${c.name} já está em batalha!',
          ));
      return;
    }
    if (_phase == _Phase.forced) {
      if (_optionalSwitch) {
        _optionalSwitch = false;
        if (i == b.playerIdx) {
          _toMain();
          return;
        }
      }
      _play(b.forceSwitch(i));
    } else {
      _play(b.switchTo(i));
    }
  }

  // Lista os integrantes do time em um painel.
  Widget _teamPanel() {
    return HudBox(
      padding: const EdgeInsets.all(3),
      child: Column(children: [
        for (var i = 0; i < b.playerTeam.length; i++) _teamRow(i),
      ]),
    );
  }

  // Desenha uma linha com ícone, nome, HP e cursor.
  Widget _teamRow(int i) {
    final c = b.playerTeam[i];
    final sel = i == _cursor;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tap(i),
      child: Container(
        height: 14,
        color: sel ? _c(HudColors.selected) : null,
        child: Row(children: [
          SizedBox(
              width: 8,
              child: sel ? const HudCursor(size: 8) : const SizedBox.shrink()),
          PixelImage(c.species.iconAsset, size: 13, palette: c.spritePalette),
          const SizedBox(width: 3),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RedText(
                  creatureLine(c),
                  color: c.fainted ? HudColors.muted : Gb.ink,
                ),
              ),
            ),
          ),
          HudBar(fraction: c.hp / c.maxHp, width: 28, height: 6),
          const SizedBox(width: 3),
          SizedBox(
            width: 40,
            height: 14,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: RedText(
                '${c.hp}/${c.maxHp}',
                color: c.fainted ? HudColors.muted : Gb.ink,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
