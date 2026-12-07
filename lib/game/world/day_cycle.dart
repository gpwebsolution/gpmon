/// Ciclo leve de dia/noite: fases, paleta e ajuste de encontros.
library;

import 'dart:ui';

import 'weather.dart';

enum DayPhase { dawn, day, dusk, night }

/// Hora do jogo (0–23). Cada minuto real equivale a uma hora, começando 08:00.
int gameHourForSeconds(int seconds) => (((seconds ~/ 60) + 8) % 24 + 24) % 24;

DayPhase dayPhaseForHour(int hour) {
  final h = ((hour % 24) + 24) % 24;
  if (h >= 5 && h < 8) return DayPhase.dawn;
  if (h >= 8 && h < 17) return DayPhase.day;
  if (h >= 17 && h < 20) return DayPhase.dusk;
  return DayPhase.night;
}

DayPhase dayPhaseForSeconds(int seconds) =>
    dayPhaseForHour(gameHourForSeconds(seconds));

/// Multiplicador de encontros por fase: noite/dusk têm mais aparições.
double encounterMultiplierForPhase(DayPhase phase) => switch (phase) {
      DayPhase.dawn => 1.10,
      DayPhase.day => 1.0,
      DayPhase.dusk => 1.15,
      DayPhase.night => 1.30,
    };

/// Ajuste adicional de encontros pelo clima atual do mapa.
double encounterMultiplierForWeather(WeatherKind weather) => switch (weather) {
      WeatherKind.none => 1.0,
      WeatherKind.rain => 1.15,
      WeatherKind.snow => 1.10,
    };

/// Taxa final (0–255) combinando fase e clima.
int encounterRateFor(
  int base, {
  required DayPhase phase,
  WeatherKind weather = WeatherKind.none,
}) {
  if (base <= 0) return 0;
  final rate = base *
      encounterMultiplierForPhase(phase) *
      encounterMultiplierForWeather(weather);
  return rate.round().clamp(0, 255);
}

/// Tinta aplicada sobre o mundo. O alfa já embutido na cor.
Color dayTint(DayPhase phase) => switch (phase) {
      DayPhase.dawn => const Color(0x18FFB070),
      DayPhase.day => const Color(0x00000000),
      DayPhase.dusk => const Color(0x20E07050),
      DayPhase.night => const Color(0x48203060),
    };

/// Cor da "luz" da fase, útil para HUD/indicadores.
Color dayAccent(DayPhase phase) => switch (phase) {
      DayPhase.dawn => const Color(0xFFF0B070),
      DayPhase.day => const Color(0xFFF8F0B0),
      DayPhase.dusk => const Color(0xFFE08060),
      DayPhase.night => const Color(0xFF6070B0),
    };
