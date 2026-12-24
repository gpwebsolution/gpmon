import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('banner de DICA e motor de dicas foram removidos', () {
    expect(File('lib/ui/tutorial_hint.dart').existsSync(), isFalse);
    expect(File('lib/game/tutorial.dart').existsSync(), isFalse);
    final main = File('lib/main.dart').readAsStringSync();
    final controller = File('lib/game/controller.dart').readAsStringSync();
    expect(main.contains('TutorialHintOverlay'), isFalse);
    expect(main.contains("'hint'"), isFalse);
    expect(controller.contains('nextTutorialHint'), isFalse);
    expect(controller.contains('clearHint'), isFalse);
    for (final path in const [
      'assets/data/strings_pt.json',
      'assets/data/strings_en.json',
    ]) {
      final strings =
          (jsonDecode(File(path).readAsStringSync()) as Map)['strings'] as Map;
      final hints = strings.keys.where((k) => k.toString().startsWith('hint_'));
      expect(hints, isEmpty, reason: path);
    }
  });
}
