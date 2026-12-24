import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/data.dart';
import 'package:gpmon/ui/fx/atlas.dart';
import 'package:gpmon/ui/fx/hud.dart';
import 'package:gpmon/ui/fx/red_font.dart';
import 'package:gpmon/ui/gb.dart';

String _longest(Iterable<String> names) {
  var best = '';
  for (final n in names) {
    if (n.length > best.length) best = n;
  }
  return best;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Data.load();
    await FxAtlas.load();
    await RedFont.load();
  });

  testWidgets('nomes longos aparecem inteiros (sem corte horizontal)',
      (tester) async {
    final species = _longest(Data.species.values.map((s) => s.name));
    final move = _longest(Data.moves.values.map((m) => m.name));
    final item = _longest(Data.items.values.map((i) => i.name));
    expect(species.length, greaterThanOrEqualTo(10));
    expect(move.length, greaterThanOrEqualTo(15));
    expect(item.length, greaterThanOrEqualTo(15));

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: Scaffold(
            body: SizedBox(
              width: 260,
              height: 400,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 84,
                    child: HudBox(
                      padding: const EdgeInsets.fromLTRB(3, 2, 3, 1),
                      child: Row(children: [
                        Expanded(
                          child: AutoFitText(
                            species.toUpperCase(),
                            style: Gb.text(size: 7.5),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  SizedBox(
                    width: 120,
                    child: MenuRow(
                      label: item.toUpperCase(),
                      selected: true,
                      onTap: () {},
                    ),
                  ),
                  SizedBox(
                    width: 100,
                    child: AutoFitText(
                      move.toUpperCase(),
                      style: Gb.text(size: 7.5),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text(species.toUpperCase()), findsOneWidget);
    expect(find.text(item.toUpperCase()), findsOneWidget);
    expect(find.text(move.toUpperCase()), findsOneWidget);

    // Um Text de uma linha com softWrap desligado deve ter sido medido sem
    // restrição horizontal. Se alguém trocar o AutoFitText/MenuRow por um
    // Text(maxLines: 1, overflow: clip), size.width < largura intrínseca e o
    // nome passa a ser cortado — o teste falha aqui.
    final paragraphs = tester.allRenderObjects.whereType<RenderParagraph>();
    expect(paragraphs, isNotEmpty);
    for (final p in paragraphs) {
      if (p.maxLines == 1 && !p.softWrap) {
        final needed = p.getMaxIntrinsicWidth(double.infinity);
        expect(
          p.size.width + 0.5,
          greaterThanOrEqualTo(needed),
          reason: 'texto cortado: "${p.text.toPlainText()}"',
        );
      }
    }
  });
}
