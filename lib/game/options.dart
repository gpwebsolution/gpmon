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
const String colorModeSgb = 'sgb';

// Garante um valor válido de velocidade de texto.
String normalizeTextSpeed(String? raw) =>
    textSpeedValues.contains(raw) ? raw! : textSpeedMedium;

// Avança ou volta a opção dando a volta na lista.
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

// Escolhe o modo de cor padrão quando o valor é inválido.
String normalizeColorMode(String? raw) =>
    raw == colorModeGb ? colorModeGb : colorModeSgb;

String nextColorMode(String? raw, int delta) {
  final mode = normalizeColorMode(raw);
  if (delta == 0) return mode;
  return mode == colorModeGb ? colorModeSgb : colorModeGb;
}

String colorModeLabel(String? raw) =>
    normalizeColorMode(raw) == colorModeGb ? 'GAME BOY' : 'SUPER GAME BOY';

const String battleStyleShift = 'shift';
const String battleStyleSet = 'set';
const List<String> battleStyleValues = [battleStyleShift, battleStyleSet];

String normalizeBattleStyle(String? raw) =>
    raw == battleStyleSet ? battleStyleSet : battleStyleShift;

String nextBattleStyle(String? raw, int delta) {
  final current = battleStyleValues.indexOf(normalizeBattleStyle(raw));
  final next = (current + delta) % battleStyleValues.length;
  return battleStyleValues[
      (next + battleStyleValues.length) % battleStyleValues.length];
}

String battleStyleLabel(String? raw) =>
    normalizeBattleStyle(raw) == battleStyleSet ? 'FIXO' : 'MUDANÇA';

// Mantém o volume entre zero e oito passos.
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

// Aumenta um pouco o texto no modo grande.
double textScaleFactor(String? raw) =>
    normalizeTextSize(raw) == textSizeLarge ? 1.12 : 1.0;

/// Opacidade máxima de clarões de tela com `reduceFlashes` ativo.
const double reducedFlashCap = 0.18;

// Limita o brilho dos flashes quando o jogador pediu.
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

Map<String, dynamic> defaultGameOptions() => <String, dynamic>{
      'textSpeed': textSpeedMedium,
      'battleAnimations': true,
      'battleStyle': battleStyleShift,
      'sound': true,
      'touchControls': false,
      'colorMode': colorModeSgb,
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
  // Junta as opções salvas com os padrões atuais.
  final merged = <String, dynamic>{...defaultGameOptions(), ...raw};
  merged['textSpeed'] = normalizeTextSpeed(optionString(raw['textSpeed']));
  merged['battleAnimations'] =
      raw['battleAnimations'] is bool ? raw['battleAnimations'] : true;
  merged['battleStyle'] =
      normalizeBattleStyle(optionString(raw['battleStyle']));
  merged.remove('dayNight');
  merged.remove('weather');
  merged.remove('shinyEnabled');
  merged.remove('testMode');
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
