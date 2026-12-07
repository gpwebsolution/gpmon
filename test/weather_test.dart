import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/world/weather.dart';

void main() {
  test('clima explícito do mapa tem prioridade', () {
    WeatherKind of(String? weather, {String bg = 'grass'}) => weatherForMap(
          'mapa',
          battleBg: bg,
          properties: {if (weather != null) 'weather': weather},
        );
    expect(of('rain'), WeatherKind.rain);
    expect(of('storm'), WeatherKind.rain);
    expect(of('snow'), WeatherKind.snow);
    expect(of('none'), WeatherKind.none);
  });

  test('fallback por bioma só molha mapas de água', () {
    expect(weatherForMap('rota', battleBg: 'water'), WeatherKind.rain);
    expect(weatherForMap('rota', battleBg: 'grass'), WeatherKind.none);
    expect(weatherForMap('caverna', battleBg: 'cave'), WeatherKind.none);
    expect(weatherForMap('ginasio', battleBg: 'gym'), WeatherKind.none);
  });

  test('contagem de partículas por clima', () {
    expect(weatherParticleCount(WeatherKind.none), 0);
    expect(weatherParticleCount(WeatherKind.rain), greaterThan(0));
    expect(weatherParticleCount(WeatherKind.snow), greaterThan(0));
  });

  test('fase e posição são determinísticas e ficam na área', () {
    const area = ui.Rect.fromLTWH(-80, -72, 160, 144);
    for (var t = 0.0; t < 3; t += 0.25) {
      expect(weatherPhase(t, 2.6, 0.3), inInclusiveRange(0.0, 1.0));
      for (var i = 0; i < 48; i++) {
        for (final kind in [WeatherKind.rain, WeatherKind.snow]) {
          final p = weatherParticleAt(i, kind, t, area);
          expect(p.dx, inInclusiveRange(area.left, area.right));
          expect(p.dy, inInclusiveRange(area.top, area.bottom));
        }
      }
    }
    expect(
      weatherParticleAt(3, WeatherKind.rain, 1.5, area),
      weatherParticleAt(3, WeatherKind.rain, 1.5, area),
    );
  });

  test('drawWeather desenha chuva e neve sem exceção', () {
    const area = ui.Rect.fromLTWH(0, 0, 160, 144);
    for (final kind in [WeatherKind.rain, WeatherKind.snow]) {
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      drawWeather(canvas, area, kind, 1.25);
      final picture = recorder.endRecording();
      expect(picture, isNotNull);
      picture.dispose();
    }
  });
}
