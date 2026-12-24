part of '../battle_overlay.dart';

/// Alterna o cursor ▼ a cada 30 frames (0,5 s a 60 Hz).
class _Blink extends FrameClockListener {
  _Blink(this.onToggle);
  final void Function() onToggle;
  int _frame = 0;

  @override
  void onClockFrame(int frame) {
    if (++_frame % 30 == 0) onToggle();
  }

  @override
  void onClockSkip() {}

  @override
  void onClockCancel() {}
}

/// Seta que pisca sem reconstruir o overlay: só este subárvore é repintada.
class _BlinkSprite extends StatelessWidget {
  const _BlinkSprite({
    required this.on,
    required this.onName,
    required this.offName,
  });

  final ValueListenable<bool> on;
  final String onName;
  final String offName;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<bool>(
        valueListenable: on,
        builder: (context, value, _) => FxSpriteView(
          name: value ? onName : offName,
          width: 6,
          height: 6,
        ),
      ),
    );
  }
}

// Widgets e lógica do HUD da batalha.
extension _BattleHud on _BattleOverlayState {
  // Caixa de informações com nome, nível, HP e status.
  Widget _infoBox(_Disp d, {required bool player}) {
    if (d.species.isEmpty) return const SizedBox.shrink();
    final statusName = _statusSprite(d.status);
    return RepaintBoundary(
      child: HudBox(
        padding: const EdgeInsets.fromLTRB(3, 2, 3, 2),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // O nome ocupa a linha inteira para nunca ser cortado; o nível
              // desce para a linha da barra de HP.
              Row(children: [
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: RedText(d.name.toUpperCase()),
                  ),
                ),
                if (statusName != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 1),
                    child: FxSpriteView(name: statusName, width: 8, height: 8),
                  ),
              ]),
              Row(children: [
                const FxSpriteView(
                  name: 'hud_level',
                  width: 16,
                  height: 8,
                ),
                RedText('${d.level}'),
                const SizedBox(width: 1),
                RedText('${Data.string('stat_hp', 'HP')}:'),
                const SizedBox(width: 1),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, constraints) => HudBar(
                      fraction: d.maxHp == 0 ? 0 : d.hp / d.maxHp,
                      width: constraints.maxWidth,
                      height: 6,
                    ),
                  ),
                ),
              ]),
              if (player)
                Row(children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: RedText('${d.hp.round()}/${d.maxHp}'),
                    ),
                  ),
                  const Spacer(),
                  HudBar(
                      fraction: d.xp / 100,
                      width: 34.0,
                      height: 4.0,
                      exp: true),
                ]),
            ]),
      ),
    );
  }

  // Escolhe o ícone de status exibido na caixa.
  String? _statusSprite(Status status) => switch (status) {
        Status.poison || Status.toxic => 'hud_status_psn',
        Status.burn => 'hud_status_brn',
        Status.paralysis => 'hud_status_par',
        Status.sleep => 'hud_status_slp',
        Status.freeze => 'hud_status_frz',
        Status.none => null,
      };
}
