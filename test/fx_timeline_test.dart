import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/ui/fx/frame_clock.dart';
import 'package:gpmon/ui/fx/timeline.dart';
import 'package:gpmon/ui/fx/timings.dart';

class _FrameCounter implements FrameClockListener {
  int frames = 0;

  @override
  void onClockFrame(int frame) => frames++;

  @override
  void onClockSkip() {}

  @override
  void onClockCancel() {}
}

void main() {
  group('FrameClock', () {
    test('acumula dt variável em passos fixos de 60 Hz', () {
      final clock = FrameClock();
      final counter = _FrameCounter();
      clock.addListener(counter);

      clock.tick(1 / 60);
      expect(counter.frames, 1);

      clock.speed = 2;
      clock.tick(1 / 60);
      expect(counter.frames, 3);

      clock.speed = 1;
      clock.tick(0.05);
      expect(counter.frames, 6);

      clock.dispose();
      expect(clock.isDisposed, isTrue);
    });

    test('dispose cancela listeners pendentes', () {
      final clock = FrameClock();
      final counter = _FrameCounter();
      clock.addListener(counter);
      clock.dispose();
      expect(clock.busy, isFalse);
    });
  });

  group('Timeline', () {
    test('duração exata e progresso por frame', () async {
      final clock = FrameClock();
      var value = -1.0;
      final future = Timeline(clock)
          .add(FxTracks.d(
            10,
            from: 0,
            to: 1,
            onUpdate: (v) => value = v,
          ))
          .play();

      clock.advance(5);
      expect(value, closeTo(0.5, 1e-9));

      clock.advance(4);
      expect(value, closeTo(0.9, 1e-9));

      clock.advance(1);
      expect(value, 1.0);
      await future;
      expect(clock.busy, isFalse);
      clock.dispose();
    });

    test('sequence executa call() na ordem e nos frames certos', () async {
      final clock = FrameClock();
      final log = <String>[];
      final future = Timeline(clock)
          .add(sequence([
            call(() => log.add('a')),
            wait(2),
            call(() => log.add('b')),
            wait(3),
            call(() => log.add('c')),
          ]))
          .play();

      expect(log, ['a']);
      clock.advance(1);
      expect(log, ['a']);
      clock.advance(1);
      expect(log, ['a', 'b']);
      clock.advance(2);
      expect(log, ['a', 'b']);
      clock.advance(1);
      expect(log, ['a', 'b', 'c']);
      await future;
      clock.dispose();
    });

    test('parallel dura o maior filho e não corta os menores', () async {
      final clock = FrameClock();
      var a = 0.0, b = 0.0;
      final future = Timeline(clock)
          .add(parallel([
            FxTracks.d(4, from: 0, to: 1, onUpdate: (v) => a = v),
            FxTracks.d(8, from: 0, to: 1, onUpdate: (v) => b = v),
          ]))
          .play();

      clock.advance(4);
      expect(a, 1.0);
      expect(b, closeTo(0.5, 1e-9));

      clock.advance(4);
      expect(b, 1.0);
      await future;
      clock.dispose();
    });

    test('cancelamento conclui o Future sem exceção e para updates', () async {
      final clock = FrameClock();
      final token = CancelToken();
      var value = -1.0;
      final future = Timeline(clock, cancelToken: token)
          .add(FxTracks.d(10, from: 0, to: 1, onUpdate: (v) => value = v))
          .play();

      clock.advance(3);
      expect(value, closeTo(0.3, 1e-9));
      final frozen = value;

      token.cancel();
      await future;
      expect(clock.busy, isFalse);

      clock.advance(5);
      expect(value, frozen);
      clock.dispose();
    });

    test('skip aplica o estado final imediatamente', () async {
      final clock = FrameClock();
      var value = -1.0;
      final future = Timeline(clock)
          .add(FxTracks.d(20, from: 0, to: 1, onUpdate: (v) => value = v))
          .play();

      clock.advance(5);
      expect(value, closeTo(0.25, 1e-9));

      clock.skip();
      await future;
      expect(value, 1.0);
      expect(clock.busy, isFalse);
      clock.dispose();
    });

    test('call() com 0 frames roda na criação da timeline', () async {
      final clock = FrameClock();
      var calls = 0;
      final future = Timeline(clock).add(call(() => calls++)).play();
      expect(calls, 1);
      await future;
      expect(clock.busy, isFalse);
      clock.dispose();
    });

    test('track interpola keyframes na ordem', () async {
      final clock = FrameClock();
      final values = <int>[];
      final future = Timeline(clock)
          .add(FxTrack<int>(
            frames: 10,
            keys: const [FxKey(0, 0), FxKey(5, 10), FxKey(10, 0)],
            lerp: (a, b, t) => (a + (b - a) * t).round(),
            onUpdate: values.add,
          ))
          .play();

      clock.advance(5);
      expect(values.last, 10);
      clock.advance(5);
      expect(values.last, 0);
      await future;
      clock.dispose();
    });
  });

  group('Timings', () {
    test('velocidade de texto em frames por caractere', () {
      expect(FxTimings.textFramesPerChar('fast'), 1);
      expect(FxTimings.textFramesPerChar('medium'), 2);
      expect(FxTimings.textFramesPerChar('slow'), 3);
      expect(FxTimings.framesForMs(1000), FxTimings.fps);
    });

    test('barra de HP sem variação retorna 0 frames (estado final)', () {
      expect(FxTimings.hpBarFrames(10, 10, 100), 0);
      expect(FxTimings.hpBarFrames(0, 0, 0), 0);
      expect(FxTimings.hpBarFrames(100, 0, 100), 96);
      expect(FxTimings.hpBarFrames(100, 99, 100), 0); // < 1 px
    });
  });
}
