import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../game/world/day_cycle.dart';
import '../../game/world/weather.dart';
import '../fx/frame_clock.dart';
import '../gb.dart';
import 'battle_climate.dart';

const Map<String, String> _battleBgAssets = {
  'grass': 'assets/images/battle_bg_grass.png',
  'water': 'assets/images/battle_bg_water.png',
  'cave': 'assets/images/battle_bg_cave.png',
  'gym': 'assets/images/battle_bg_gym.png',
};

/// Caminho do fundo de batalha para um contexto (`grass`, `water`, `cave`,
/// `gym`), com fallback para grama.
String battleBgAsset(String key) =>
    _battleBgAssets[key] ?? _battleBgAssets['grass']!;

const Map<String, String> _vsBackdropAssets = {
  'rival': 'assets/images/vs_bg_rival.png',
  'leader': 'assets/images/vs_bg_leader.png',
  'elite': 'assets/images/vs_bg_elite.png',
  'champion': 'assets/images/vs_bg_champion.png',
  'default': 'assets/images/vs_bg_default.png',
};

/// Fundo da tela de VS conforme o sprite do treinador.
String trainerVsBackdrop(String sprite) {
  final s = sprite.toLowerCase();
  if (s.contains('champion')) return _vsBackdropAssets['champion']!;
  if (s.contains('elite')) return _vsBackdropAssets['elite']!;
  if (s.contains('leader')) return _vsBackdropAssets['leader']!;
  if (s.contains('rival')) return _vsBackdropAssets['rival']!;
  return _vsBackdropAssets['default']!;
}

/// Rótulo de classe exibido na tela de VS.
String trainerVsLabel(String sprite) {
  final s = sprite.toLowerCase();
  if (s.contains('champion')) return 'CAMPEÃO';
  if (s.contains('elite')) return 'ELITE DOS QUATRO';
  if (s.contains('leader')) return 'LÍDER DE GINÁSIO';
  if (s.contains('rival')) return 'RIVAL';
  return 'TREINADOR';
}

/// Separa o frame lógico 160×144 do viewport real da batalha.
///
/// No modo [immersive] a cena 160×144 é escalada por [FittedBox] (com pixels
/// nítidos) e o fundo do contexto cobre toda a área restante em retrato e
/// paisagem, com uma moldura/parallax leve. Fora do modo imersivo o
/// comportamento é idêntico ao antigo [GbScaled].
class BattleViewport extends StatelessWidget {
  final Widget child;
  final bool immersive;
  final String background;
  final WeatherKind weather;
  final DayPhase dayPhase;

  const BattleViewport({
    super.key,
    required this.child,
    this.immersive = true,
    this.background = 'grass',
    this.weather = WeatherKind.none,
    this.dayPhase = DayPhase.day,
  });

  @override
  Widget build(BuildContext context) {
    // A cena lógica é 160×144 e não comporta escalas de texto muito grandes.
    // O jogo já tem sua própria opção de fonte grande (até ~1.12); limitamos a
    // escala do sistema para evitar overflow nos menus fixos.
    final media = MediaQuery.of(context);
    final clamped = media.copyWith(
      textScaler: media.textScaler.clamp(maxScaleFactor: 1.15),
    );
    return MediaQuery(data: clamped, child: _buildBody(context));
  }

  Widget _buildBody(BuildContext context) {
    if (!immersive) return GbScaled(child: child);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF071120),
            image: DecorationImage(
              image: AssetImage(battleBgAsset(background)),
              fit: BoxFit.cover,
              filterQuality: FilterQuality.none,
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: _BattleAtmosphere(theme: background),
          ),
        ),
        Positioned.fill(
          child: BattleClimateOverlay(weather: weather, dayPhase: dayPhase),
        ),
        Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: Gb.screenW,
              height: Gb.screenH,
              child: DefaultTextStyle(style: Gb.text(), child: child),
            ),
          ),
        ),
      ],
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
