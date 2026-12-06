import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/ui/fx/fade.dart';
import 'package:gpmon/ui/fx/frame_clock.dart';

void main() {
  test('fade out chega a 1 no frame exato e conclui uma vez', () {
    final clock = FrameClock();
    var done = 0;
    final fade = FadeTimeline(
      out: true,
      totalFrames: 10,
      onComplete: () => done++,
    )..start(clock);
    expect(fade.value, 0);
    clock.advance(9);
    expect(fade.value, closeTo(0.9, 0.0001));
    expect(done, 0);
    clock.advance(1);
    expect(fade.value, 1);
    expect(done, 1);
    expect(fade.done, isTrue);
    clock.advance(5);
    expect(done, 1);
  });

  test('fade in vai de 1 a 0 e some do relógio', () {
    final clock = FrameClock();
    final fade = FadeTimeline(out: false, totalFrames: 8)..start(clock);
    expect(fade.value, 1);
    clock.advance(4);
    expect(fade.value, closeTo(0.5, 0.0001));
    clock.advance(4);
    expect(fade.value, 0);
    expect(clock.busy, isFalse);
  });

  test('skip conclui no destino sem esperar frames', () {
    final clock = FrameClock();
    var done = 0;
    final fade = FadeTimeline(
      out: true,
      totalFrames: 12,
      onComplete: () => done++,
    )..start(clock);
    clock.advance(3);
    clock.skip();
    expect(fade.value, 1);
    expect(done, 1);
    expect(clock.busy, isFalse);
  });

  test('cancel não dispara onComplete', () {
    final clock = FrameClock();
    var done = 0;
    final fade = FadeTimeline(
      out: true,
      totalFrames: 12,
      onComplete: () => done++,
    )..start(clock);
    clock.advance(2);
    fade.cancel();
    expect(done, 0);
    expect(clock.busy, isFalse);
  });

  test('duração zero não divide por zero', () {
    final clock = FrameClock();
    final fade = FadeTimeline(out: true, totalFrames: 0)..start(clock);
    clock.advance(1);
    expect(fade.value, 1);
  });
}
