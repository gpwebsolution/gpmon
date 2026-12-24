/// Temporização dos tiles animados do overworld.
///
/// `home/vcopy.asm` (`UpdateMovingBgTiles`) roda a cada VBlank: a água gira
/// no ciclo de 21 frames (`hMovingBGTilesCounter1` chega a 20) e as flores
/// usam o contador de 8 posições (`wMovingBGTilesCounter2`) logo em seguida.
library;

import '../../ui/fx/timings.dart';

/// Fases de rotação da água: direita 3 passos, volta 3, esquerda 1, volta 1.
// Ordem de rotação dos frames da água no overworld.
const List<int> waterAnimFrames = [0, 1, 2, 3, 2, 1, 0, 3];

/// Flores: frame 0 em duas fases, depois 1 e 2.
// Fases das flores com o frame zero repetido.
const List<int> flowerAnimFrames = [0, 0, 1, 2];

/// Número de ciclos de 21 frames decorridos em [seconds].
// Converte segundos em contagem de ciclos de 21 frames.
int movingBgTick(double seconds) {
  if (seconds <= 0) return 0;
  return (seconds * FxTimings.fps / FxTimings.movingBgTile).floor();
}

/// Frame da água em [seconds] (ciclo de 8 × 21 frames).
// Usa máscara de 3 bits para repetir o ciclo.
int waterAnimFrame(double seconds) =>
    waterAnimFrames[movingBgTick(seconds) & 7];

/// Frame da flor em [seconds] (ciclo de 4 × 21 frames).
int flowerAnimFrame(double seconds) =>
    flowerAnimFrames[movingBgTick(seconds) & 3];
