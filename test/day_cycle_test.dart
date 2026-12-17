import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/world/day_cycle.dart';
import 'package:gpmon/game/world/weather.dart';

void main() {
  test('hora do jogo começa às 08:00 e avança 1h por minuto real', () {
    expect(gameHourForSeconds(0), 8);
    expect(gameHourForSeconds(59), 8);
    expect(gameHourForSeconds(60), 9);
    expect(gameHourForSeconds(60 * 16), 0); // 08 + 16 = 24 -> 0
    expect(gameHourForSeconds(60 * 40), 0); // dá a volta
  });

  test('fases do dia nas fronteiras', () {
    expect(dayPhaseForHour(4), DayPhase.night);
    expect(dayPhaseForHour(5), DayPhase.dawn);
    expect(dayPhaseForHour(7), DayPhase.dawn);
    expect(dayPhaseForHour(8), DayPhase.day);
    expect(dayPhaseForHour(16), DayPhase.day);
    expect(dayPhaseForHour(17), DayPhase.dusk);
    expect(dayPhaseForHour(19), DayPhase.dusk);
    expect(dayPhaseForHour(20), DayPhase.night);
    expect(dayPhaseForHour(-1), DayPhase.night);
  });

  test('noite/dusk aumentam a taxa e clima soma outro bônus', () {
    expect(encounterMultiplierForPhase(DayPhase.night),
        greaterThan(encounterMultiplierForPhase(DayPhase.dusk)));
    expect(encounterMultiplierForPhase(DayPhase.dusk),
        greaterThan(encounterMultiplierForPhase(DayPhase.dawn)));
    expect(encounterMultiplierForPhase(DayPhase.dawn),
        greaterThan(encounterMultiplierForPhase(DayPhase.day)));

    final day = encounterRateFor(40, phase: DayPhase.day);
    final night = encounterRateFor(40, phase: DayPhase.night);
    final rain =
        encounterRateFor(40, phase: DayPhase.day, weather: WeatherKind.rain);
    expect(day, 40);
    expect(night, greaterThan(day));
    expect(rain, greaterThan(day));
    expect(encounterRateFor(0, phase: DayPhase.night), 0);
    expect(encounterRateFor(255, phase: DayPhase.night), 255);
  });

  test('paleta da noite escurece mais que amanhecer e dia é transparente', () {
    expect(dayTint(DayPhase.day).a, 0);
    expect(dayTint(DayPhase.night).a, greaterThan(dayTint(DayPhase.dusk).a));
    expect(dayTint(DayPhase.dusk).a, greaterThan(dayTint(DayPhase.dawn).a));
    expect(dayAccent(DayPhase.night), isNot(dayAccent(DayPhase.day)));
  });

  test('efeitos ambientais começam desligados e podem ser ativados', () {
    final ctrl = GameController();
    expect(ctrl.dayNightEnabled, isFalse);
    expect(ctrl.dynamicWeatherEnabled, isFalse);
    ctrl.toggleDayNight();
    ctrl.toggleWeather();
    expect(ctrl.dayNightEnabled, isTrue);
    expect(ctrl.dynamicWeatherEnabled, isTrue);
    expect(ctrl.state.options['dayNight'], isTrue);
    expect(ctrl.state.options['weather'], isTrue);
    ctrl.dispose();
  });

  test('controller acumula playTimeSeconds a partir de dt', () {
    final ctrl = GameController();
    final before = ctrl.state.playTimeSeconds;
    for (var i = 0; i < 30; i++) {
      ctrl.tickPlayTime(0.5);
    }
    expect(ctrl.state.playTimeSeconds, before + 15);
    ctrl.dispose();
  });
}
