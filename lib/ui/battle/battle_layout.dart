/// Quadro lógico adaptativo da cena de batalha.
///
/// A largura lógica é sempre 160; a altura varia de 144 a 224 conforme a
/// proporção da área disponível. A área inferior (menu + diálogo) tem altura
/// fixa e fica ancorada embaixo; a arena ocupa o restante no topo.
///
/// `BattleLayout.forSize` é uma função pura: recebe a área física (em pixels
/// lógicos) e devolve posições proporcionais para sprites, HUD, entradas e
/// efeitos, sem depender de estado global.
library;

import 'dart:math' as math;
import 'dart:ui';

class BattleLayout {
  BattleLayout({
    required this.width,
    required this.height,
    required this.arenaHeight,
    required this.bottomHeight,
    required this.scale,
  });

  /// Largura lógica fixa.
  static const double baseWidth = 160;

  /// Limites da altura lógica.
  static const double minHeight = 144;
  static const double maxHeight = 224;

  /// Altura reservada ao menu + diálogo, ancorada embaixo.
  static const double fixedBottomHeight = 46;

  final double width;
  final double height;

  /// Altura da arena (topo), já descontando a área inferior.
  final double arenaHeight;

  /// Altura da área inferior (menu + diálogo).
  final double bottomHeight;

  /// Fator de escala efetivo para desenhar o quadro lógico na área física.
  final double scale;

  /// Constrói o layout a partir da área física disponível.
  factory BattleLayout.forSize(double w, double h) {
    final safeW = w.isFinite && w > 0 ? w : baseWidth;
    final safeH = h.isFinite && h > 0 ? h : minHeight;
    final widthScale = safeW / baseWidth;
    final height = (safeH / widthScale).clamp(minHeight, maxHeight);
    var scale = math.min(safeW / baseWidth, safeH / height);
    if (scale >= 2) {
      final rounded = scale.roundToDouble();
      if ((scale - rounded).abs() < 0.02) scale = rounded;
    }
    return BattleLayout(
      width: baseWidth,
      height: height,
      arenaHeight: height - fixedBottomHeight,
      bottomHeight: fixedBottomHeight,
      scale: scale,
    );
  }

  /// Layout padrão (160×144) para usos defensivos antes do primeiro build.
  factory BattleLayout.standard() => BattleLayout.forSize(baseWidth, minHeight);

  double get bottomTop => arenaHeight;

  double get _arenaFrac => arenaHeight / 98.0;

  // Centros proporcionais à arena (34/98 e 64/98 no quadro original).
  Offset get enemyCenter => Offset(width * 124 / 160, arenaHeight * 34 / 98);
  Offset get playerCenter => Offset(width * 38 / 160, arenaHeight * 64 / 98);
  Offset get enemyEntry => Offset(width * 146 / 160, arenaHeight * 14 / 98);
  Offset get playerEntry => Offset(width * 22 / 160, arenaHeight * 84 / 98);

  /// Centro aproximado do efeito de captura.
  Offset get captureBurst => Offset(width * 140 / 160, arenaHeight * 52 / 98);

  Offset centerOf(bool player) => player ? playerCenter : enemyCenter;

  /// Sprite de 64×64 centrado no respectivo centro.
  Rect get enemySpriteRect => Rect.fromCenter(
        center: enemyCenter,
        width: 64,
        height: 64,
      );
  Rect get playerSpriteRect => Rect.fromCenter(
        center: playerCenter,
        width: 64,
        height: 64,
      );

  /// Caixas de HP/nome. A do jogador fica logo acima do menu.
  Rect get enemyInfoRect => const Rect.fromLTWH(4, 6, 84, 20);
  Rect get playerInfoRect => Rect.fromLTWH(72, arenaHeight - 34, 86, 28);

  /// Recuo vertical usado por detalhes decorativos do cenário.
  double get arenaScale => _arenaFrac;
}
