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

/// Modo Teste (QA) é sempre opt-in e começa desligado.
bool testModeOptionEnabled(Map<String, dynamic> options) =>
    options['testMode'] == true;

/// Variante shiny é opt-in (1/512) e começa desligada.
bool shinyOptionEnabled(Map<String, dynamic> options) =>
    options['shinyEnabled'] == true || options['shiny'] == true;

Map<String, dynamic> defaultGameOptions() => <String, dynamic>{
      'textSpeed': textSpeedMedium,
      'battleAnimations': true,
      'dayNight': false,
      'weather': false,
      'testMode': false,
      'shinyEnabled': false,
      'sound': true,
      'touchControls': false,
      'colorMode': colorModeGbc,
      'screenMode': screenModeDefault,
      'classicMode': false,
      'volumeMaster': 1.0,
      'volumeBgm': 0.55,
      'volumeSfx': 0.80,
      'dpadSensitivity': dpadNormal,
      'textSize': textSizeNormal,
      'highContrast': false,
      'reduceFlashes': false,
      'vibration': true,
      'language': languagePt,
    };

/// Devolve o texto apenas quando o valor salvo é string; outros tipos caem no
/// fallback do normalizador em vez de lançar exceção de cast.
String? optionString(Object? raw) => raw is String ? raw : null;

double normalizeVolume(Object? raw, double fallback) {
  if (raw is num && raw.isFinite) {
    return raw.toDouble().clamp(0.0, 1.0).toDouble();
  }
  return fallback;
}

/// Completa defaults e descarta tipos inválidos sem perder opções desconhecidas.
Map<String, dynamic> normalizeOptions(Map<String, dynamic> raw) {
  final merged = <String, dynamic>{...defaultGameOptions(), ...raw};
  merged['textSpeed'] = normalizeTextSpeed(optionString(raw['textSpeed']));
  merged['battleAnimations'] =
      raw['battleAnimations'] is bool ? raw['battleAnimations'] : true;
  merged['dayNight'] = raw['dayNight'] == true;
  merged['weather'] = raw['weather'] == true;
  merged['testMode'] = raw['testMode'] == true;
  final shiny = raw['shinyEnabled'] ?? raw['shiny'];
  merged['shinyEnabled'] = shiny is bool ? shiny : false;
  merged['sound'] = raw['sound'] is bool ? raw['sound'] : true;
  merged['touchControls'] =
      raw['touchControls'] is bool ? raw['touchControls'] : false;
  merged['colorMode'] = normalizeColorMode(optionString(raw['colorMode']));
  merged['screenMode'] = normalizeScreenMode(optionString(raw['screenMode']));
  merged['classicMode'] =
      raw['classicMode'] is bool ? raw['classicMode'] : false;
  merged['volumeMaster'] = normalizeVolume(raw['volumeMaster'], 1.0);
  merged['volumeBgm'] = normalizeVolume(raw['volumeBgm'], 0.55);
  merged['volumeSfx'] = normalizeVolume(raw['volumeSfx'], 0.80);
  merged['dpadSensitivity'] =
      normalizeDpadSensitivity(optionString(raw['dpadSensitivity']));
  merged['textSize'] = normalizeTextSize(optionString(raw['textSize']));
  merged['highContrast'] = raw['highContrast'] == true;
  merged['reduceFlashes'] = raw['reduceFlashes'] == true;
  merged['vibration'] = raw['vibration'] is bool ? raw['vibration'] : true;
  merged['language'] = normalizeLanguage(optionString(raw['language']));
  return merged;
}
