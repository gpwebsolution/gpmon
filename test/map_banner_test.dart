import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/controller.dart';
import 'package:gpmon/game/maps.dart';
import 'package:gpmon/ui/fx/red_font.dart';
import 'package:gpmon/ui/map_banner_overlay.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Maps.load();
    await RedFont.load();
  });

  void useGbViewport(WidgetTester tester) {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(160, 144);
    addTearDown(tester.view.reset);
  }

  test('entrar no mapa publica o nome em maiúsculas e reinicia o token', () {
    final c = GameController();
    addTearDown(c.dispose);

    expect(c.mapBannerName, isNull);
    expect(c.mapBannerToken, 0);

    c.onMapEntered('pallet_town');
    expect(c.mapBannerName, 'PALLET TOWN');
    final first = c.mapBannerToken;
    expect(first, 1);

    c.onMapEntered('pallet_town');
    expect(c.mapBannerName, 'PALLET TOWN');
    expect(c.mapBannerToken, first + 1);
  });

  testWidgets('faixa aparece por 2 s, reinicia ao trocar e some',
      (tester) async {
    useGbViewport(tester);
    final c = GameController();
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MapBannerOverlay(ctrl: c),
    ));
    expect(find.byKey(const Key('mapBanner')), findsNothing);

    c.onMapEntered('pallet_town');
    await tester.pump();
    expect(find.text('PALLET TOWN'), findsOneWidget);
    final rect = tester.getRect(find.byKey(const Key('mapBanner')));
    expect(rect.left, greaterThanOrEqualTo(0));
    expect(rect.right, lessThanOrEqualTo(160));

    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('PALLET TOWN'), findsOneWidget);

    c.onMapEntered('pallet_town');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1500));
    expect(find.text('PALLET TOWN'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 501));
    expect(find.byKey(const Key('mapBanner')), findsNothing);
  });

  testWidgets('nomes longos cabem na largura da tela', (tester) async {
    useGbViewport(tester);
    final c = GameController();
    addTearDown(c.dispose);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      home: MapBannerOverlay(ctrl: c),
    ));
    c.onMapEntered('safari_zone_center_rest_house');
    await tester.pump();
    final rect = tester.getRect(find.byKey(const Key('mapBanner')));
    expect(rect.right, lessThanOrEqualTo(160));
    expect(rect.width, lessThanOrEqualTo(156));
    expect(tester.takeException(), isNull);
  });
}
