/// Paletas SGB dos gráficos nativos da Fase 5.
///
/// Valores espelham `data/sgb/sgb_palettes.asm` (`SuperPalettes`) do Red,
/// convertidos de RGB555 para RGB888 com `(c << 3) | (c >> 2)`.
library;

import 'package:flutter/widgets.dart';

class Phase5Palettes {
  Phase5Palettes._();

  /// PAL_TOWNMAP.
  static const townMap = [
    Color(0xFFFFEFFF),
    Color(0xFFA5D6FF),
    Color(0xFF8CBD52),
    Color(0xFF181010),
  ];

  /// PAL_LOGO1 na versão Vermelha (logo do título).
  static const title = [
    Color(0xFFFFEFFF),
    Color(0xFFF7F78C),
    Color(0xFFAD0021),
    Color(0xFF739CEF),
  ];

  /// PAL_LOGO1 na versão Azul (vermelho e azul trocam de posição).
  static const titleBlue = [
    Color(0xFFFFEFFF),
    Color(0xFFF7F78C),
    Color(0xFF739CEF),
    Color(0xFFAD0021),
  ];

  /// PAL_LOGO2.
  static const titleLogo2 = [
    Color(0xFFFFEFFF),
    Color(0xFFF7F78C),
    Color(0xFF9494C6),
    Color(0xFF393984),
  ];

  /// PAL_GAMEFREAK.
  static const gameFreak = [
    Color(0xFFFFEFFF),
    Color(0xFFFFE773),
    Color(0xFFC6A552),
    Color(0xFF181010),
  ];

  /// PAL_SLOTS1 (fundo do caça-níqueis; igual nas versões Vermelha e Azul).
  static const slots1 = [
    Color(0xFFFFEFFF),
    Color(0xFFD6ADB5),
    Color(0xFFDEA531),
    Color(0xFF181010),
  ];

  /// PAL_SLOTS2 da versão Vermelha.
  static const slots2 = [
    Color(0xFFFFEFFF),
    Color(0xFFFFFF8C),
    Color(0xFFCE8CAD),
    Color(0xFF181010),
  ];

  /// PAL_SLOTS3 da versão Vermelha.
  static const slots3 = [
    Color(0xFFFFEFFF),
    Color(0xFFB5FF84),
    Color(0xFFCE8CAD),
    Color(0xFF181010),
  ];

  /// PAL_SLOTS4 da versão Vermelha.
  static const slots4 = [
    Color(0xFFFFEFFF),
    Color(0xFF849CEF),
    Color(0xFFCE8CAD),
    Color(0xFF181010),
  ];

  /// PAL_SLOTS2 da versão Azul (amarelo + azul).
  static const slotsBlue2 = [
    Color(0xFFFFEFFF),
    Color(0xFFFFFF8C),
    Color(0xFF849CEF),
    Color(0xFF181010),
  ];

  /// PAL_SLOTS3 da versão Azul (verde + azul).
  static const slotsBlue3 = [
    Color(0xFFFFEFFF),
    Color(0xFFB5FF84),
    Color(0xFF849CEF),
    Color(0xFF181010),
  ];

  /// PAL_SLOTS4 da versão Azul (rosa + azul).
  static const slotsBlue4 = [
    Color(0xFFFFEFFF),
    Color(0xFFCE8CAD),
    Color(0xFF849CEF),
    Color(0xFF181010),
  ];

  /// PAL_MEWMON (paleta genérica de menus, troca e sprites de overworld).
  static const mew = [
    Color(0xFFFFEFFF),
    Color(0xFFF7B58C),
    Color(0xFF84739C),
    Color(0xFF181010),
  ];

  /// PAL_PURPLEMON (intro de Nidorino/Gengar).
  static const purpleMon = [
    Color(0xFFFFEFFF),
    Color(0xFFEFD6EF),
    Color(0xFFAD7BAD),
    Color(0xFF181010),
  ];

  /// PAL_BADGE (insígnias e ficha do treinador).
  static const badge = [
    Color(0xFFFFEFFF),
    Color(0xFFF7B58C),
    Color(0xFF5A7BBD),
    Color(0xFF181010),
  ];

  /// PAL_YELLOWMON.
  static const yellowMon = [
    Color(0xFFFFEFFF),
    Color(0xFFFFE773),
    Color(0xFFD6A500),
    Color(0xFF181010),
  ];

  /// PAL_REDMON (jogador a pé, bicicleta, surf e pesca).
  static const redMon = [
    Color(0xFFFFEFFF),
    Color(0xFFFFA55A),
    Color(0xFFD65231),
    Color(0xFF181010),
  ];

  /// PAL_BLUEMON.
  static const blueMon = [
    Color(0xFFFFEFFF),
    Color(0xFF94A5DE),
    Color(0xFF5A7BBD),
    Color(0xFF181010),
  ];
}
