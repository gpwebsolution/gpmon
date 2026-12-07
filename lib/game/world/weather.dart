/// Clima do mundo: chuva e neve determinísticas (sem timers/aleatório).
library;

import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

enum WeatherKind { none, rain, snow }

/// Resolve o clima pelo campo `weather` do mapa, com fallback por bioma.
WeatherKind weatherForMap(
  String id, {
  String battleBg = 'grass',
  Map<String, dynamic> properties = const {},
}) {
  final raw = properties['weather']?.toString().toLowerCase();
  switch (raw) {
    case 'rain':
    case 'storm':
      return WeatherKind.rain;
    case 'snow':
      return WeatherKind.snow;
    case 'none':
      return WeatherKind.none;
  }
  if (battleBg == 'water') return WeatherKind.rain;
  return WeatherKind.none;
}

int weatherParticleCount(WeatherKind kind) => switch (kind) {
      WeatherKind.none => 0,
      WeatherKind.rain => 48,
      WeatherKind.snow => 36,
    };

/// Fase 0..1 de uma partícula em [time] segundos (determinística).
double weatherPhase(double time, double speed, double seed) {
  final v = time * speed + seed;
  return v - v.floorToDouble();
}

/// Posição de uma partícula dentro de [area], sem estado aleatório.
Offset weatherParticleAt(int i, WeatherKind kind, double time, Rect area) {
  if (kind == WeatherKind.none) return area.topLeft;
  final w = area.width;
  final h = area.height;
  switch (kind) {
    case WeatherKind.none:
      return area.topLeft;
    case WeatherKind.rain:
      final seed = i * 0.61803;
      final x = area.left + weatherPhase(time, 0.9, seed) * w;
      final y = area.top + weatherPhase(time, 2.6, seed * 1.7) * h;
      return Offset(x, y);
    case WeatherKind.snow:
      final seed = i * 0.7548;
      final drift = sin(time * 1.3 + i) * 3;
      final x = (area.left + weatherPhase(time, 0.35, seed) * w + drift).clamp(
        area.left,
        area.right,
      );
      final y = area.top + weatherPhase(time, 0.55, seed * 1.3) * h;
      return Offset(x, y);
  }
}

/// Desenha chuva/neve em coordenadas de mundo, atrás do HUD.
final Paint _weatherTintPaint = Paint()..isAntiAlias = false;
final Paint _weatherParticlePaint = Paint()..isAntiAlias = false;

/// Buffer reaproveitado para desenhar as linhas de chuva num único comando.
final Float32List _rainPoints = Float32List(
  weatherParticleCount(WeatherKind.rain) * 4,
);

void drawWeather(Canvas canvas, Rect area, WeatherKind kind, double time) {
  if (kind == WeatherKind.none) return;
  final rain = kind == WeatherKind.rain;
  _weatherTintPaint.color = rain
      ? const Color.fromRGBO(42, 74, 102, 0.10)
      : const Color.fromRGBO(224, 240, 255, 0.06);
  canvas.drawRect(area, _weatherTintPaint);

  _weatherParticlePaint.color = rain
      ? const Color.fromRGBO(184, 216, 240, 0.55)
      : const Color.fromRGBO(255, 255, 255, 0.85);
  final count = weatherParticleCount(kind);
  if (rain) {
    final w = area.width;
    final h = area.height;
    for (var i = 0; i < count; i++) {
      final seed = i * 0.61803;
      final x = area.left + weatherPhase(time, 0.9, seed) * w;
      final y = area.top + weatherPhase(time, 2.6, seed * 1.7) * h;
      final o = i * 4;
      _rainPoints[o] = x;
      _rainPoints[o + 1] = y;
      _rainPoints[o + 2] = x - 1;
      _rainPoints[o + 3] = y - 5;
    }
    canvas.drawRawPoints(
      PointMode.lines,
      _rainPoints,
      _weatherParticlePaint,
    );
    return;
  }

  for (var i = 0; i < count; i++) {
    final p = weatherParticleAt(i, kind, time, area);
    final size = i % 3 == 0 ? 2.0 : 1.0;
    canvas.drawRect(
      Rect.fromLTWH(p.dx, p.dy, size, size),
      _weatherParticlePaint,
    );
  }
}
