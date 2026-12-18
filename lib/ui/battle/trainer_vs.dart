import 'package:flutter/material.dart';

import '../fx/atlas.dart';
import '../fx/palette_image.dart';
import '../fx/hud.dart';
import '../gb.dart';
import 'battle_viewport.dart';

/// Tela de VS exibida na entrada de batalhas contra treinadores.
///
/// Tem fundo próprio por tipo de adversário (rival, líder, Elite, Campeão),
/// um retrato ampliado do sprite, o rótulo da classe e o nome. As animações
/// são dirigidas por frames pelo [BattleOverlay]; aqui só recebemos os valores
/// já interpolados.
class TrainerVsBar extends StatelessWidget {
  const TrainerVsBar({
    super.key,
    required this.name,
    required this.sprite,
    this.portrait = '',
    this.palette,
    this.trainerClass = '',
    this.reveal = 1,
    this.dx = 0,
    this.dy = 0,
    this.spriteOpacity = 1,
  });

  /// Nome do treinador mostrado no painel.
  final String name;

  /// Sprite do atlas de FX (ex.: `trainer_champion`).
  final String sprite;

  /// Retrato nativo 56×56 (tem prioridade sobre [sprite] quando não vazio).
  final String portrait;

  /// Paleta de 4 tons do retrato no modo COR.
  final List<Color>? palette;

  /// Classe do treinador (`brock`, `lorelei`, `rival1`… no Gen 1); define o
  /// fundo e o rótulo quando o sprite não traz a categoria.
  final String trainerClass;

  /// Revelação do painel, de 0 (escondido) a 1 (visível).
  final double reveal;

  /// Deslocamento horizontal do sprite (usado na entrada/saída).
  final double dx;

  /// Deslocamento vertical do sprite (usado na entrada).
  final double dy;

  /// Opacidade do sprite.
  final double spriteOpacity;

  /// Tamanho do retrato grande. Maior que os 56 px do atlas para destacar o
  /// treinador na cena, mantendo o pixel nítido.
  static const double spriteSize = 96;

  Widget _portrait() {
    if (portrait.isNotEmpty) {
      final p = palette;
      if (p != null) {
        return PaletteImage(asset: portrait, size: spriteSize, palette: p);
      }
      return Image.asset(
        portrait,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.none,
        errorBuilder: (_, __, ___) => FxSpriteView(
          name: sprite,
          width: spriteSize,
          height: spriteSize,
        ),
      );
    }
    return FxSpriteView(
      name: sprite,
      width: spriteSize,
      height: spriteSize,
    );
  }

  @override
  Widget build(BuildContext context) {
    final backdrop = trainerVsBackdrop(sprite, trainerClass: trainerClass);
    final label = trainerVsLabel(sprite, trainerClass: trainerClass);
    final r = reveal.clamp(0.0, 1.0);
    return IgnorePointer(
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: r,
              child: Image.asset(
                backdrop,
                fit: BoxFit.fill,
                filterQuality: FilterQuality.none,
              ),
            ),
          ),
          Positioned(
            left: 6,
            top: 4,
            child: Opacity(
              opacity: r,
              child: PixelText(
                'VS',
                scale: 3,
                color: const Color(0xFFF8F8D8),
              ),
            ),
          ),
          Positioned(
            left: 58 + dx,
            top: 4 + dy,
            width: spriteSize,
            height: spriteSize,
            child: Opacity(
              opacity: spriteOpacity.clamp(0.0, 1.0),
              child: _portrait(),
            ),
          ),
          Positioned(
            left: 4,
            top: 104,
            width: 152,
            height: 36,
            child: Opacity(
              opacity: r,
              child: HudBox(
                padding: const EdgeInsets.fromLTRB(6, 3, 6, 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PixelText(label, scale: 1, color: Gb.mid),
                    const SizedBox(height: 2),
                    SizedBox(
                      width: 140,
                      height: 14,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: PixelText(name.toUpperCase(), scale: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
