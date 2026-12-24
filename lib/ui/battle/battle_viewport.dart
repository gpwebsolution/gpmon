import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../game/data.dart';
import '../../game/encounter_transition.dart';
import '../gb.dart';
import '../fx/palette.dart';
import '../fx/palette_image.dart';
import 'battle_layout.dart';

const battleBgClassicAsset = 'assets/images/battle_bg_classic.png';
const battleBgClassicTallAsset = 'assets/images/battle_bg_classic_tall.png';
const battlePlatformClassicAsset = 'assets/images/battle_platform_classic.png';

/// Plataforma neutra desenhada sob cada criatura (cenário clássico do Red).
String battlePlatformAsset(String key) => battlePlatformClassicAsset;

/// Fundo claro clássico de batalha (independente do bioma).
String battleBgAsset(String key) => battleBgClassicAsset;

/// Fundo claro clássico alto (160×224), usado quando a arena cresce em retrato.
String battleBgTallAsset(String key) => battleBgClassicTallAsset;

// Mapa de fundos da tela de VS por tipo de treinador.
const Map<String, String> _vsBackdropAssets = {
  'rival': 'assets/images/vs_bg_rival.png',
  'leader': 'assets/images/vs_bg_leader.png',
  'elite': 'assets/images/vs_bg_elite.png',
  'champion': 'assets/images/vs_bg_champion.png',
  'default': 'assets/images/vs_bg_default.png',
};

/// Fundo da tela de VS conforme o sprite e/ou a classe do treinador.
String trainerVsBackdrop(String sprite, {String trainerClass = ''}) {
  return switch (trainerKindFor(null, sprite, trainerClass: trainerClass)) {
    TrainerKind.champion => _vsBackdropAssets['champion']!,
    TrainerKind.elite => _vsBackdropAssets['elite']!,
    TrainerKind.leader => _vsBackdropAssets['leader']!,
    TrainerKind.rival => _vsBackdropAssets['rival']!,
    TrainerKind.trainer => _vsBackdropAssets['default']!,
  };
}

/// Rótulo de classe exibido na tela de VS, localizado em strings_pt/en.
String trainerVsLabel(String sprite, {String trainerClass = ''}) {
  return switch (trainerKindFor(null, sprite, trainerClass: trainerClass)) {
    TrainerKind.champion => Data.string('battle_vs_champion', 'CAMPEÃO'),
    TrainerKind.elite => Data.string('battle_vs_elite', 'ELITE DOS QUATRO'),
    TrainerKind.leader => Data.string('battle_vs_leader', 'LÍDER DE GINÁSIO'),
    TrainerKind.rival => Data.string('battle_vs_rival', 'RIVAL'),
    TrainerKind.trainer => Data.string('battle_vs_trainer', 'TREINADOR'),
  };
}

// Widget que desenha a batalha preenchendo toda a tela.
/// Desenha a batalha num quadro lógico que preenche toda a área disponível.
///
/// O quadro parte de 160×144 e cresce em altura (telas altas) ou largura
/// (telas largas); fundo e cena acompanham essa área, sem tarjas. A
/// área inferior (menu + diálogo) fica ancorada embaixo, em largura total.
class BattleViewport extends StatelessWidget {
  final Widget Function(BuildContext context, BattleLayout layout) builder;
  final String background;

  /// Chave da camada capturável (fundo + cena) para efeitos de tela.
  final GlobalKey? captureKey;

  const BattleViewport({
    super.key,
    required this.builder,
    this.background = 'grass',
    this.captureKey,
  });

  @override
  // Ajusta escala de texto e calcula layout disponível.
  Widget build(BuildContext context) {
    // A cena lógica não comporta escalas de texto muito grandes. O jogo já
    // tem sua própria opção de fonte grande; limitamos a escala do sistema.
    final media = MediaQuery.of(context);
    final clamped = media.copyWith(
      textScaler: media.textScaler.clamp(maxScaleFactor: 1.15),
    );
    return MediaQuery(
      data: clamped,
      child: LayoutBuilder(
        builder: (context, constraints) {
          // O fundo cobre toda a área de jogo (inclusive a faixa da câmera);
          // HUD, sprites e menus ficam dentro da área segura.
          final padding = MediaQuery.paddingOf(context);
          final contentW =
              math.max(1.0, constraints.maxWidth - padding.horizontal);
          final contentH =
              math.max(1.0, constraints.maxHeight - padding.vertical);
          final layout = BattleLayout.forSize(contentW, contentH);
          final backdrop = BattleLayout.forSize(
            constraints.maxWidth,
            constraints.maxHeight,
          );
          return _buildBody(context, layout, backdrop, padding);
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    BattleLayout layout,
    BattleLayout backdrop,
    EdgeInsets padding,
  ) {
    // Cena lógica desenhada pelo construtor recebido.
    final scene = SizedBox(
      key: const Key('battle-scene'),
      width: layout.width,
      height: layout.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          DefaultTextStyle(
            style: Gb.text(),
            child: builder(context, layout),
          ),
        ],
      ),
    );

    // Camada capturável para efeitos de tela.
    return RepaintBoundary(
      key: const Key('battle-frame'),
      child: ColoredBox(
        color: PaletteService.colorOf(context, const Color(0xFF071120)),
        child: RepaintBoundary(
          key: captureKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Fundo em tela cheia, atrás das barras/câmera do sistema.
              _background(context, backdrop),
              Positioned.fromRect(
                rect: Rect.fromLTWH(
                  padding.left,
                  padding.top,
                  layout.width * layout.scale,
                  layout.height * layout.scale,
                ),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: scene,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _background(BuildContext context, BattleLayout backdrop) {
    final tall = backdrop.height > BattleLayout.minHeight + 0.5;
    final asset =
        tall ? battleBgTallAsset(background) : battleBgAsset(background);
    return Positioned.fill(
      child: ModeImage(
        asset,
        // `cover` preserva a proporção da arte em qualquer tela. Esticar
        // (`fill`) deformava a paisagem em telas largas/tablet.
        fit: BoxFit.cover,
        alignment: Alignment.center,
        filterQuality: FilterQuality.none,
        errorBuilder: (_, __, ___) => ColoredBox(
          color: PaletteService.colorOf(context, const Color(0xFFFFF8E8)),
        ),
      ),
    );
  }
}
