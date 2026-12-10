import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/preload.dart';
import 'package:gpmon/ui/boot_splash.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sprites do mundo e logo estão no bundle para a splash', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    for (final name in GamePreloader.worldSprites) {
      final path = 'assets/images/$name';
      expect(assets, contains(path), reason: path);
    }
    expect(assets, contains('assets/images/logo.png'));
  });

  testWidgets('splash mostra a logo e o aviso de carregamento', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: BootSplash()));
    expect(find.text('CARREGANDO...'), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<AssetImage>());
    expect((image.image as AssetImage).assetName, 'assets/images/logo.png');
    await tester.pump();
  });
}
