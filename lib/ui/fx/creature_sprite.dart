import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../gb.dart';
import 'frame_clock.dart';
import 'palette.dart';
import 'timings.dart';

/// Fase 0/1 do idle de uma criatura para um frame do [FrameClock].
int creatureIdlePhase(int frame) => FxTimings.idlePhaseForFrame(frame);

/// Sprite de criatura com sombra padronizada e idle de dois frames.
///
/// O idle é apenas um deslocamento vertical de 1 px alternado a cada
/// [FxTimings.idleStep] frames; o [FrameClock] só notifica o
/// [ValueListenableBuilder] quando a fase muda, sem recriar a árvore a cada
/// frame.
class CreatureSprite extends StatefulWidget {
  const CreatureSprite({
    super.key,
    required this.asset,
    required this.size,
    this.idle = true,
    this.shadow = true,
    this.palette,
  });

  final String asset;
  final double size;
  final bool idle;
  final bool shadow;

  /// Paleta de 4 tons do modo COR; nula mantém o PNG DMG original.
  final List<Color>? palette;

  @override
  State<CreatureSprite> createState() => _CreatureSpriteState();
}

// Guarda o relógio e alterna a fase do idle da criatura.
class _CreatureSpriteState extends State<CreatureSprite>
    with SingleTickerProviderStateMixin {
  final FrameClock _clock = FrameClock();
  final ValueNotifier<int> _phase = ValueNotifier<int>(0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    // Cada tick atualiza o relógio e avisa quando a fase muda.
    _ticker = createTicker((elapsed) {
      _clock.tick(elapsed.inMicroseconds / 1000000);
      final phase = creatureIdlePhase(_clock.frame);
      if (phase != _phase.value) _phase.value = phase;
    });
    if (widget.idle) _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _phase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          if (widget.shadow)
            Positioned(
              left: widget.size * 0.18,
              right: widget.size * 0.18,
              bottom: widget.size * 0.02,
              height: widget.size * 0.14,
              child: CustomPaint(
                painter: _CreatureShadowPainter(
                  PaletteService.colorOf(context, const Color(0x33000000)),
                ),
              ),
            ),
          ValueListenableBuilder<int>(
            valueListenable: _phase,
            builder: (_, phase, __) {
              final bob = widget.idle && phase == 1 ? -1.0 : 0.0;
              // Sobe 1 pixel na fase 1 para simular respiração.
              return Transform.translate(
                offset: Offset(0, bob),
                child: PixelImage(
                  widget.asset,
                  size: widget.size,
                  palette: widget.palette,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// Desenha a sombra oval simples abaixo da criatura.
class _CreatureShadowPainter extends CustomPainter {
  const _CreatureShadowPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.drawOval(
      Offset.zero & size,
      Paint()
        ..color = color
        ..isAntiAlias = false,
    );
  }

  @override
  bool shouldRepaint(covariant _CreatureShadowPainter oldDelegate) =>
      oldDelegate.color != color;
}
