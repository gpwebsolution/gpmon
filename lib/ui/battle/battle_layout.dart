/// Quadro lógico adaptativo da cena de batalha.
///
/// O quadro cresce a partir de 160×144 para preencher exatamente a área
/// disponível: telas altas ganham altura lógica e telas largas ganham largura
/// lógica, sem tarjas. A área inferior (menu + diálogo) tem altura fixa e fica
/// ancorada embaixo; a arena ocupa o restante no topo.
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

  /// Altura lógica mínima (proporção 10:9); cresce em telas altas.
  static const double minHeight = 144;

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
  ///
  /// A escala é a maior que ainda cabe em 160×144; o quadro lógico então
  /// absorve a sobra em largura ou altura, preenchendo toda a área.
  factory BattleLayout.forSize(double w, double h) {
    final safeW = w.isFinite && w > 0 ? w : baseWidth;
    final safeH = h.isFinite && h > 0 ? h : minHeight;
    var scale = math.min(safeW / baseWidth, safeH / minHeight);
    if (scale <= 0 || !scale.isFinite) scale = 1;
    if (scale >= 2) {
      final rounded = scale.roundToDouble();
      if ((scale - rounded).abs() < 0.02) scale = rounded;
    }
    final width = safeW / scale;
    final height = safeH / scale;
    return BattleLayout(
      width: width,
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
  Rect get playerInfoRect =>
      Rect.fromLTWH(width - 88, arenaHeight - 34, 86, 28);

  /// Recuo vertical usado por detalhes decorativos do cenário.
  double get arenaScale => _arenaFrac;
}
