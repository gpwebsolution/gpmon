/// Coordenadas e medidas fixas da cena de batalha (160×144).
///
/// Centraliza os números mágicos da arena para que a responsividade (F31-T3)
/// possa ajustar o quadro lógico sem espalhar constantes pelos widgets.
library;

import 'dart:ui';

class BattleLayout {
  const BattleLayout._();

  static const double width = 160;
  static const double height = 144;

  /// Altura da arena (sprites + HUD); o menu ocupa o restante abaixo.
  static const double arenaHeight = 98;
  static const double bottomTop = arenaHeight;
  static const double teamPanelHeight = arenaHeight;

  static const Offset enemyCenter = Offset(124, 34);
  static const Offset playerCenter = Offset(38, 64);
  static const Offset enemyEntry = Offset(146, 14);
  static const Offset playerEntry = Offset(22, 84);

  /// Centro aproximado do efeito de captura.
  static const Offset captureBurst = Offset(140, 52);

  static Offset centerOf(bool player) => player ? playerCenter : enemyCenter;
}
