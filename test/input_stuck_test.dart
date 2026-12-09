import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/input.dart';
import 'package:gpmon/game/maps.dart';

InputRouter _router() => InputRouter()
  ..repeatDelay = const Duration(milliseconds: 100)
  ..repeatInterval = const Duration(milliseconds: 50);

void main() {
  test('empilhar handler corta repetição e direção segurada', () {
    fakeAsync((async) {
      final input = _router();
      final first = <Btn>[];
      final second = <Btn>[];
      input.push(first.add);
      input.down(Btn.down);
      async.elapse(const Duration(milliseconds: 220));
      expect(first, isNotEmpty);
      expect(input.heldDir, Dir.down);
      final before = first.length;

      input.push(second.add);
      expect(input.heldDir, isNull);
      async.elapse(const Duration(seconds: 1));
      expect(second, isEmpty, reason: 'novo handler sem novo toque');
      expect(first.length, before, reason: 'repetição antiga deve parar');
    });
  });

  test('remover handler solta direção e cancela o timer', () {
    fakeAsync((async) {
      final input = _router();
      final calls = <Btn>[];
      void handler(Btn b) => calls.add(b);
      input.push(handler);
      input.down(Btn.left);
      async.elapse(const Duration(milliseconds: 220));
      final before = calls.length;
      expect(input.heldDir, Dir.left);

      input.remove(handler);
      expect(input.heldDir, isNull);
      async.elapse(const Duration(seconds: 1));
      expect(calls.length, before);
      expect(input.uiActive, isFalse);
    });
  });

  test('clearHeld (ciclo de vida) para a repetição sem desmontar a UI', () {
    fakeAsync((async) {
      final input = _router();
      final calls = <Btn>[];
      input.push(calls.add);
      input.down(Btn.right);
      async.elapse(const Duration(milliseconds: 220));
      final before = calls.length;

      input.clearHeld();
      expect(input.heldDir, isNull);
      expect(input.uiActive, isTrue);
      async.elapse(const Duration(seconds: 1));
      expect(calls.length, before);
    });
  });
}
