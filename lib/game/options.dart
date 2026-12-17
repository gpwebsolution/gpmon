/// Normalização e ciclos das opções do jogador.
///
/// As opções ficam em `GameState.options` (e vão para o save). A UI só usa
/// estes helpers para não repetir listas/limites.
library;

const String textSpeedSlow = 'slow';
const String textSpeedMedium = 'medium';
const String textSpeedFast = 'fast';

const List<String> textSpeedValues = [
  textSpeedSlow,
  textSpeedMedium,
  textSpeedFast,
];

const String colorModeGb = 'gb';
const String colorModeGbc = 'gbc';

const List<String> colorModeValues = [colorModeGbc, colorModeGb];

String normalizeTextSpeed(String? raw) =>
    textSpeedValues.contains(raw) ? raw! : textSpeedMedium;

String nextTextSpeed(String? raw, int delta) {
  final current = textSpeedValues.indexOf(normalizeTextSpeed(raw));
  final next = (current + delta) % textSpeedValues.length;
  return textSpeedValues[
      (next + textSpeedValues.length) % textSpeedValues.length];
}

String textSpeedLabel(String? raw) => switch (normalizeTextSpeed(raw)) {
      textSpeedSlow => 'LENTO',
      textSpeedFast => 'RÁPIDO',
      _ => 'MÉDIO',
    };

String normalizeColorMode(String? raw) =>
    raw == colorModeGb ? colorModeGb : colorModeGbc;

String nextColorMode(String? raw, int delta) {
  final mode = normalizeColorMode(raw);
  if (delta == 0) return mode;
  return mode == colorModeGb ? colorModeGbc : colorModeGb;
}

String colorModeLabel(String? raw) =>
    normalizeColorMode(raw) == colorModeGb ? 'GB' : 'GBC';

int nextVolumeStep(int step, int delta) => (step + delta).clamp(0, 8).toInt();

double volumeStepValue(int step) => nextVolumeStep(step, 0) / 8;

const String dpadSlow = 'slow';
const String dpadNormal = 'normal';
const String dpadFast = 'fast';

const List<String> dpadSensitivityValues = [dpadSlow, dpadNormal, dpadFast];

String normalizeDpadSensitivity(String? raw) =>
    dpadSensitivityValues.contains(raw) ? raw! : dpadNormal;

String nextDpadSensitivity(String? raw, int delta) {
  final current = dpadSensitivityValues.indexOf(normalizeDpadSensitivity(raw));
  final next = (current + delta) % dpadSensitivityValues.length;
  return dpadSensitivityValues[
      (next + dpadSensitivityValues.length) % dpadSensitivityValues.length];
}

String dpadSensitivityLabel(String? raw) =>
    switch (normalizeDpadSensitivity(raw)) {
      dpadSlow => 'LENTO',
      dpadFast => 'RÁPIDO',
      _ => 'NORMAL',
    };

/// (atraso antes de repetir, intervalo entre repetições) em milissegundos.
(int, int) dpadRepeatTiming(String? raw) =>
    switch (normalizeDpadSensitivity(raw)) {
      dpadSlow => (480, 150),
      dpadFast => (220, 60),
      _ => (350, 100),
    };

const String textSizeNormal = 'normal';
const String textSizeLarge = 'large';

const List<String> textSizeValues = [textSizeNormal, textSizeLarge];

String normalizeTextSize(String? raw) =>
    textSizeValues.contains(raw) ? raw! : textSizeNormal;

String nextTextSize(String? raw, int delta) {
  final current = textSizeValues.indexOf(normalizeTextSize(raw));
  final next = (current + delta) % textSizeValues.length;
  return textSizeValues[(next + textSizeValues.length) % textSizeValues.length];
}

String textSizeLabel(String? raw) =>
    normalizeTextSize(raw) == textSizeLarge ? 'GRANDE' : 'NORMAL';

double textScaleFactor(String? raw) =>
    normalizeTextSize(raw) == textSizeLarge ? 1.12 : 1.0;

String contrastLabel(bool high) => high ? 'ALTO' : 'NORMAL';

String reduceFlashesLabel(bool reduced) => reduced ? 'REDUZIDOS' : 'NORMAIS';

/// Opacidade máxima de clarões de tela com `reduceFlashes` ativo.
const double reducedFlashCap = 0.18;

double limitFlashAlpha(double alpha, {required bool reduceFlashes}) =>
    reduceFlashes && alpha > reducedFlashCap ? reducedFlashCap : alpha;

const String screenModeDefault = 'default';
const String screenModeWide = 'wide';

const List<String> screenModeValues = [screenModeDefault, screenModeWide];

String normalizeScreenMode(String? raw) =>
    screenModeValues.contains(raw) ? raw! : screenModeDefault;

String nextScreenMode(String? raw, int delta) {
  final current = screenModeValues.indexOf(normalizeScreenMode(raw));
  final next = (current + delta) % screenModeValues.length;
  return screenModeValues[
      (next + screenModeValues.length) % screenModeValues.length];
}

String screenModeLabel(String? raw) =>
    normalizeScreenMode(raw) == screenModeWide ? 'AMPLA' : 'PADRÃO';

/// Tamanho lógico (em tiles de 16 px) da janela fixa do modo PADRÃO.
const double screenLogicalWidth = 160;
const double screenLogicalHeight = 144;

const String languagePt = 'pt';
const String languageEn = 'en';

const List<String> languageValues = [languagePt, languageEn];

String normalizeLanguage(String? raw) =>
    languageValues.contains(raw) ? raw! : languagePt;

String nextLanguage(String? raw, int delta) {
  final current = languageValues.indexOf(normalizeLanguage(raw));
  final next = (current + delta) % languageValues.length;
  return languageValues[(next + languageValues.length) % languageValues.length];
}

/// Efeitos ambientais (dia/noite e clima) são opcionais e começam desligados.
bool dayNightOptionEnabled(Map<String, dynamic> options) =>
    options['dayNight'] == true;

bool weatherOptionEnabled(Map<String, dynamic> options) =>
    options['weather'] == true;
