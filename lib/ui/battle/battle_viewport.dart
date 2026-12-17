import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../game/data.dart';
import '../../game/encounter_transition.dart';
import '../../game/world/day_cycle.dart';
import '../../game/world/weather.dart';
import '../fx/frame_clock.dart';
import '../gb.dart';
import 'battle_climate.dart';
import 'battle_layout.dart';

const Map<String, String> _battleBgAssets = {
  'grass': 'assets/images/battle_bg_grass.png',
  'water': 'assets/images/battle_bg_water.png',
  'cave': 'assets/images/battle_bg_cave.png',
  'gym': 'assets/images/battle_bg_gym.png',
};

const Map<String, String> _battleBgTallAssets = {
  'grass': 'assets/images/battle_bg_grass_tall.png',
  'water': 'assets/images/battle_bg_water_tall.png',
  'cave': 'assets/images/battle_bg_cave_tall.png',
  'gym': 'assets/images/battle_bg_gym_tall.png',
};

const Map<String, String> _battlePlatformAssets = {
  'grass': 'assets/images/battle_platform_grass.png',
  'water': 'assets/images/battle_platform_water.png',
  'cave': 'assets/images/battle_platform_cave.png',
  'gym': 'assets/images/battle_platform_gym.png',
};

/// Plataforma isolada desenhada sob cada criatura, com fallback para grama.
String battlePlatformAsset(String key) =>
    _battlePlatformAssets[key] ?? _battlePlatformAssets['grass']!;

/// Caminho do fundo de batalha para um contexto (`grass`, `water`, `cave`,
/// `gym`), com fallback para grama.
String battleBgAsset(String key) =>
    _battleBgAssets[key] ?? _battleBgAssets['grass']!;

/// Fundo de batalha alto (160×224) usado quando a arena cresce em retrato.
String battleBgTallAsset(String key) =>
    _battleBgTallAssets[key] ?? _battleBgTallAssets['grass']!;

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

/// Desenha a batalha num quadro lógico que preenche toda a área disponível.
///
/// O quadro parte de 160×144 e cresce em altura (telas altas) ou largura
/// (telas largas); fundo, clima e cena acompanham essa área, sem tarjas. A
/// área inferior (menu + diálogo) fica ancorada embaixo, em largura total.
class BattleViewport extends StatelessWidget {
  final Widget Function(BuildContext context, BattleLayout layout) builder;
  final String background;
  final WeatherKind weather;
  final DayPhase dayPhase;

  /// Chave da camada capturável (fundo + cena) para efeitos de tela.
  final GlobalKey? captureKey;

  const BattleViewport({
    super.key,
    required this.builder,
    this.background = 'grass',
    this.weather = WeatherKind.none,
    this.dayPhase = DayPhase.day,
    this.captureKey,
  });

  @override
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
    final scene = SizedBox(
      key: const Key('battle-scene'),
      width: layout.width,
      height: layout.height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: _BattleAtmosphere(theme: background),
            ),
          ),
          Positioned.fill(
            child: RepaintBoundary(
              child: BattleClimateOverlay(weather: weather, dayPhase: dayPhase),
            ),
          ),
          DefaultTextStyle(
            style: Gb.text(),
            child: builder(context, layout),
          ),
        ],
      ),
    );

    return RepaintBoundary(
      key: const Key('battle-frame'),
      child: ColoredBox(
        color: const Color(0xFF071120),
        child: RepaintBoundary(
          key: captureKey,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Fundo em tela cheia, atrás das barras/câmera do sistema.
              _background(backdrop),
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

  Widget _background(BattleLayout backdrop) {
    final tall = backdrop.height > BattleLayout.minHeight + 0.5;
    final asset =
        tall ? battleBgTallAsset(background) : battleBgAsset(background);
    return Positioned.fill(
      child: Image.asset(
        asset,
        // `cover` preserva a proporção da arte em qualquer tela. Esticar
        // (`fill`) deformava a paisagem em telas largas/tablet.
        fit: BoxFit.cover,
        alignment: Alignment.center,
        filterQuality: FilterQuality.none,
        errorBuilder: (_, __, ___) =>
            ColoredBox(color: tall ? Gb.bg : Gb.shade),
      ),
    );
  }
}

class _BattleAtmosphere extends StatefulWidget {
  final String theme;
  const _BattleAtmosphere({required this.theme});

  @override
  State<_BattleAtmosphere> createState() => _BattleAtmosphereState();
}

class _BattleAtmosphereState extends State<_BattleAtmosphere>
    with SingleTickerProviderStateMixin {
  final FrameClock _clock = FrameClock(speed: 0.6);
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _clock.tick(elapsed.inMicroseconds / 1000000);
      _frame.value = _clock.frame;
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AtmospherePainter(_frame, widget.theme),
      size: Size.infinite,
    );
  }
}

class _AtmospherePainter extends CustomPainter {
  final ValueNotifier<int> frame;
  final String theme;
  _AtmospherePainter(this.frame, this.theme) : super(repaint: frame);

  static const Map<String, Color> _colors = {
    'grass': Color(0xFFB8E694),
    'water': Color(0xFFA8D8F8),
    'cave': Color(0xFFFFB060),
    'gym': Color(0xFFE0D0FF),
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final color = _colors[theme] ?? _colors['grass']!;
    final f = frame.value.toDouble();
    final mote = Paint()..isAntiAlias = false;
    for (var i = 0; i < 14; i++) {
      final speed = 0.18 + (i % 4) * 0.10;
      final span = size.width + 24;
      final x = ((i * 47 + f * speed) % span) - 12;
      final y = (i * 41 % size.height) + math.sin(f / 36 + i) * 3;
      mote.color = color.withValues(alpha: 0.10 + (i % 3) * 0.04);
      canvas.drawRect(
        Rect.fromLTWH(x, y, i.isEven ? 2 : 1, i.isEven ? 2 : 3),
        mote,
      );
    }
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..isAntiAlias = false
      ..color = color.withValues(alpha: 0.22);
    canvas.drawRect(
      Rect.fromLTWH(1, 1, size.width - 2, size.height - 2),
      framePaint,
    );
    final accent = Paint()
      ..isAntiAlias = false
      ..color = color.withValues(alpha: 0.30);
    for (final corner in [
      const Offset(1, 1),
      Offset(size.width - 9, 1),
      Offset(1, size.height - 5),
      Offset(size.width - 9, size.height - 5),
    ]) {
      canvas.drawRect(Rect.fromLTWH(corner.dx, corner.dy, 8, 4), accent);
    }
  }

  @override
  bool shouldRepaint(covariant _AtmospherePainter oldDelegate) =>
      oldDelegate.theme != theme;
}
