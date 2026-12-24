import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/ui/gb.dart';

void main() {
  testWidgets('GbScaled preenche o espaço mesmo sob Stack solto',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 360,
          child: Stack(children: [
            GbScaled(
                child: ColoredBox(
                    key: const Key('conteudo'), color: Colors.black)),
          ]),
        ),
      ),
    ));
    final rect = tester.getRect(find.byKey(const Key('conteudo')));
    expect(rect.width, closeTo(400, 0.01));
    expect(rect.height, closeTo(360, 0.01));
  });

  testWidgets('GbScaled mantém proporção 10:9 em área larga', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Center(
        child: SizedBox(
          width: 400,
          height: 300,
          child: Stack(children: [
            GbScaled(
                child: ColoredBox(
                    key: const Key('conteudo'), color: Colors.black)),
          ]),
        ),
      ),
    ));
    final rect = tester.getRect(find.byKey(const Key('conteudo')));
    expect(rect.height, closeTo(300, 0.01));
    expect(rect.width, closeTo(300 * 10 / 9, 0.01));
  });
}
