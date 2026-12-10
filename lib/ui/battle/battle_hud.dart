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

extension _BattleHud on _BattleOverlayState {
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
              Row(children: [
                Expanded(
                  child: PixelText(
                    d.name.toUpperCase(),
                    maxWidth: player ? 48 : 46,
                  ),
                ),
                if (statusName != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: FxSpriteView(name: statusName, width: 8, height: 8),
                  ),
                PixelText(
                  '${Data.string('stat_level', 'Nv')}${d.level}',
                ),
              ]),
              const SizedBox(height: 1),
              HudBar(
                  fraction: d.maxHp == 0 ? 0 : d.hp / d.maxHp,
                  width: player ? 64.0 : 60.0,
                  height: 6),
              if (player)
                Row(children: [
                  PixelText('${d.hp.round()}/${d.maxHp}'),
                  const Spacer(),
                  HudBar(
                      fraction: d.xp / 100,
                      width: 34.0,
                      height: 4.0,
                      exp: true),
                  const SizedBox(width: 1),
                  _BlinkSprite(
                    on: _arrowOn,
                    onName: 'hud_arrow_down_a',
                    offName: 'hud_arrow_down_b',
                  ),
                ]),
            ]),
      ),
    );
  }

  String? _statusSprite(Status status) => switch (status) {
        Status.poison || Status.toxic => 'hud_status_psn',
        Status.burn => 'hud_status_brn',
        Status.paralysis => 'hud_status_par',
        Status.sleep => 'hud_status_slp',
        Status.freeze => 'hud_status_frz',
        Status.none => null,
      };
}
