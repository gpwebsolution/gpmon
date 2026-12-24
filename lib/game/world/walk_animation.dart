/// Animação de caminhada do overworld, derivada do Pokémon Red.
///
/// `home/overworld.asm` e `engine/overworld/movement.asm`:
/// - o jogador anda 2 px por iteração do overworld (30 Hz), completando um
///   tile de 16 px em 8 iterações = 16 frames a 60 FPS
///   (`FxTimings.walkStep`);
/// - a bicicleta avança duas vezes por iteração, então faz um tile em
///   8 frames a 60 FPS;
/// - um NPC anda 1 px por iteração com `WalkAnimationCounter = 16`, então
///   faz um tile em 32 frames a 60 FPS;
/// - `UpdatePlayerSprite`/`UpdateSpriteInWalkingAnimation` incrementam o
///   contador de animação numa iteração sim, noutra não (a cada 4
///   iterações = 8 frames a 60 FPS), formando 4 fases:
///   parado → passo → parado → passo espelhado (pé alternado).
/// - no jogador as 4 fases se repetem a cada dois tiles contínuos; no NPC
///   cabem no próprio tile (32 frames).
library;

import '../../ui/fx/timings.dart';
import 'map_models.dart';

/// Folha usada para resolver `frame`: jogador (`red_walk`/`red_bike`/
/// `red_surf`) ou personagem genérico (`chars/gen1`, 2 poses por direção,
/// 8 poses no total).
enum WalkSheetKind { red, npc }

/// Resultado puro da animação: quadro na folha + espelhamento horizontal.
// Resultado imutável usado para desenhar o sprite.
class WalkPose {
  const WalkPose({required this.frame, required this.mirror});

  final int frame;
  final bool mirror;

  @override
  bool operator ==(Object other) =>
      other is WalkPose && other.frame == frame && other.mirror == mirror;

  @override
  int get hashCode => Object.hash(frame, mirror);

  @override
  String toString() => 'WalkPose(frame: $frame, mirror: $mirror)';
}

/// 16 frames por tile a 60 FPS para o jogador (≈0,267 s).
// Constantes derivadas dos timings originais do Red.
const int walkStepFrames = FxTimings.walkStep;

/// 8 frames por tile montado na bicicleta.
const int bikeStepFrames = walkStepFrames ~/ 2;

/// 32 frames por tile para NPCs (metade da velocidade do jogador).
const int npcStepFrames = walkStepFrames * 2;

/// 8 frames a 60 FPS por fase da animação (4 fases = 32 frames).
const int walkPhaseFrames = walkStepFrames ~/ 2;

/// Fase (0..3) da animação para um tempo contínuo de caminhada em segundos.
int walkPhaseAt(double seconds) {
  if (seconds.isNaN || seconds <= 0) return 0;
  final frame = (seconds * FxTimings.fps).floor();
  return (frame ~/ walkPhaseFrames) & 3;
}

/// Calcula o quadro e o espelhamento para uma direção e fase (0..3).
///
/// Em cima/baixo a quarta fase espelha o passo (pé alternado). No jogador
/// a arte lateral é sempre a mesma e `right` é espelhado; nos NPCs a folha
/// já contém a pose da direita espelhada na origem.
WalkPose walkAnimationFrame(
  Dir dir,
  int phase, {
  WalkSheetKind kind = WalkSheetKind.red,
}) {
  // Normaliza fase para 0..3 e alterna passo.
  final quarter = phase & 3;
  final stepping = quarter.isOdd;
  final mirroredStep = (dir == Dir.up || dir == Dir.down) && quarter == 3;

  // Folhas do jogador e dos NPCs têm leiautes diferentes.
  switch (kind) {
    case WalkSheetKind.red:
      final base = switch (dir) {
        Dir.down => 0,
        Dir.up => 1,
        Dir.left || Dir.right => 2,
      };
      return WalkPose(
        frame: base + (stepping ? 3 : 0),
        mirror: dir == Dir.right || mirroredStep,
      );
    case WalkSheetKind.npc:
      final base = switch (dir) {
        Dir.down => 0,
        Dir.up => 2,
        Dir.left => 4,
        Dir.right => 6,
      };
      return WalkPose(
        frame: base + (stepping ? 1 : 0),
        mirror: mirroredStep,
      );
  }
}
