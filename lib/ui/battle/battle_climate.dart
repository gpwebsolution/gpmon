import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../game/world/day_cycle.dart';
import '../../game/world/weather.dart';
import '../fx/frame_clock.dart';

/// Converte a chave salva em [Battle.battleWeather] para [WeatherKind].
WeatherKind battleWeatherKind(String raw) => switch (raw.toLowerCase()) {
      'rain' || 'storm' => WeatherKind.rain,
      'snow' => WeatherKind.snow,
      _ => WeatherKind.none,
    };

/// Converte a chave salva em [Battle.battleDayPhase] para [DayPhase].
DayPhase battleDayPhaseKind(String raw) => switch (raw.toLowerCase()) {
      'dawn' => DayPhase.dawn,
      'dusk' => DayPhase.dusk,
      'night' => DayPhase.night,
      _ => DayPhase.day,
    };

/// Tinta de dia/noite + chuva/neve animadas sobre a cena de batalha.
///
/// As partículas usam [drawWeather], a mesma função do mapa, para manter o
/// clima coerente entre mundo e batalha.
class BattleClimateOverlay extends StatefulWidget {
  const BattleClimateOverlay({
    super.key,
    this.weather = WeatherKind.none,
    this.dayPhase = DayPhase.day,
  });

  final WeatherKind weather;
  final DayPhase dayPhase;

  @override
  State<BattleClimateOverlay> createState() => _BattleClimateOverlayState();
}

class _BattleClimateOverlayState extends State<BattleClimateOverlay>
    with SingleTickerProviderStateMixin {
  final FrameClock _clock = FrameClock();
  final ValueNotifier<int> _frame = ValueNotifier<int>(0);
  late final Ticker _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      _clock.tick(elapsed.inMicroseconds / 1000000);
      _frame.value = _clock.frame;
    })
      ..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: CustomPaint(
        painter: _ClimatePainter(_frame, widget.weather, widget.dayPhase),
        size: Size.infinite,
      ),
    );
  }
}

class _ClimatePainter extends CustomPainter {
  _ClimatePainter(this.frame, this.weather, this.dayPhase)
      : _tintPaint = Paint()
          ..color = dayTint(dayPhase)
          ..isAntiAlias = false,
        super(repaint: frame);

  final ValueNotifier<int> frame;
  final WeatherKind weather;
  final DayPhase dayPhase;
  final Paint _tintPaint;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final area = Offset.zero & size;
    if (dayTint(dayPhase).a > 0.01) {
      canvas.drawRect(area, _tintPaint);
    }
    drawWeather(canvas, area, weather, frame.value / 60.0);
  }

  @override
  bool shouldRepaint(covariant _ClimatePainter old) =>
      old.weather != weather || old.dayPhase != dayPhase;
}
