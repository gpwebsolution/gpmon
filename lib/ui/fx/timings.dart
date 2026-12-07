/// Tempos de animação do GPMON, todos expressos em **frames a 60 FPS**.
///
/// Regra do projeto: nenhuma duração de animação em milissegundos soltos.
/// Use sempre [FxTimings] (ou [FxTimings.framesForMs] ao adaptar algo legado)
/// para manter o ritmo "Game Boy" previsível em qualquer dispositivo.
library;

class FxTimings {
  FxTimings._();

  /// Taxa fixa da simulação de animação.
  static const int fps = 60;

  /// Duração de um frame em segundos (usada pelo [FrameClock]).
  static const double frameSeconds = 1 / fps;

  // --------------------------------------------------------------- Game Boy
  /// Piscada de sprite atingido: 3 frames ligado / 3 desligado.
  static const int blinkOn = 3;
  static const int blinkOff = 3;

  /// Um golpe faz o alvo piscar 3 vezes.
  static const int hitBlinks = 3;

  /// Flash de paleta curto.
  static const int paletteFlash = 3;

  /// Tremor de tela de golpe físico (curto / forte).
  static const int screenShakeShort = 8;
  static const int screenShakeStrong = 16;

  /// Câmera de golpe: aproximação no impacto e deslocamento (parallax).
  static const int cameraZoom = 12;
  static const int cameraZoomStrong = 18;
  static const int cameraPan = 14;

  /// Um passo no overworld leva 16 frames por tile.
  static const int walkStep = 16;

  /// Aviso "!" de treinador.
  static const int trainerAlert = 33; // ~0,55 s

  /// Fade de tela para warps e comandos de script (12 frames = 200 ms).
  static const int fadeOut = 12;
  static const int fadeIn = 12;

  // --------------------------------------------------------------- Texto
  /// Frames por caractere em cada velocidade de texto.
  static int textFramesPerChar(String? speed) => switch (speed) {
        'fast' => 1,
        'slow' => 3,
        _ => 2,
      };

  /// Intervalo do efeito de máquina de escrever na velocidade escolhida.
  static Duration textTypeDelay(String? speed) => Duration(
        milliseconds: (textFramesPerChar(speed) * 1000 / fps).round(),
      );

  /// Tempo que uma mensagem pronta fica na tela (sem A).
  static const int messageHold = 39; // ~0,65 s

  // --------------------------------------------------------------- Batalha
  static const int introFlash = 23; // ~380 ms
  static const int introWipe = 26; // ~430 ms (transição de entrada)
  static const int introFlashStrong = 31; // ~520 ms (inimigo mais forte)
  static const int introWipeStrong = 40; // ~670 ms (inimigo mais forte)

  static int introWipeFrames(bool strong) =>
      strong ? introWipeStrong : introWipe;

  static int introFlashFrames(bool strong) =>
      strong ? introFlashStrong : introFlash;
  static const int trainerSlide = 22; // ~370 ms (treinador entra)
  static const int trainerExit = 12; // ~200 ms (treinador sai)
  static const int sendOutPause = 8; // ~130 ms antes de arremessar
  static const int materialize = 18; // ~300 ms (criatura se forma)
  static const int recall = 20; // ~330 ms (feixe de retorno)
  static const int statusApply = 20; // ~330 ms (status aplicado)
  static const int statChange = 24; // ~400 ms (setas de atributo)
  static const int battleFadeOut = 24; // ~400 ms (saída da batalha)
  /// Idle de criaturas: dois frames (0 = base, 1 = leve respiração).
  static const int idleStep = 45; // ~750 ms por frame

  /// Fase 0/1 do idle para um frame do [FrameClock].
  static int idlePhaseForFrame(int frame) => (frame ~/ idleStep) & 1;

  static const int burst = 20; // ~340 ms
  static const int attackFx = 14; // ~240 ms
  static const int hitFlash = 11; // ~180 ms
  static const int slideIn = 16; // ~260 ms
  static const int faintFall = 26; // ~430 ms
  static const int evolveFx = 43; // ~720 ms (trecho de pisca)
  static const int throwBall = 28; // ~460 ms
  static const int shakeBall = 13; // ~210 ms
  static const int ballBreak = 14; // ~240 ms
  static const int captureSuccess = 17; // ~280 ms
  static const int hpDrain = 13; // ~210 ms (fallback)
  static const int hpPause = 5; // ~90 ms

  /// A barra de HP do Red tem 48 pixels e anima 2 frames por pixel.
  static const int hpBarPixels = 48;
  static const int hpBarFramesPerPixel = 2;

  /// Duração da animação de HP proporcional à variação da barra.
  static int hpBarFrames(int from, int to, int maxHp) {
    if (maxHp <= 0 || from == to) return 0;
    final diff = (from - to).abs();
    final pixels = (diff * hpBarPixels / maxHp).round().clamp(0, hpBarPixels);
    return pixels * hpBarFramesPerPixel;
  }

  static const int ballPause = 4; // ~70 ms
  static const int shortPause = 9; // ~150 ms
  static const int mediumPause = 15; // ~250 ms
  static const int longPause = 16; // ~260 ms
  static const int endPause = 27; // ~450 ms

  /// Converte milissegundos legados para frames (arredondando para cima).
  static int framesForMs(num ms) => (ms * fps / 1000).ceil();

  /// Converte frames para milissegundos (apenas para logs/diagnóstico).
  static int msForFrames(int frames) => (frames * 1000 / fps).round();
}
