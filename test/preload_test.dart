import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:gpmon/game/preload.dart';
import 'package:gpmon/ui/boot_splash.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sprites do mundo e pokébola estão no bundle para a splash', () async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final assets = manifest.listAssets().toSet();
    for (final name in GamePreloader.worldSprites) {
      final path = 'assets/images/$name';
      expect(assets, contains(path), reason: path);
    }
    expect(assets, contains('assets/images/logo.png'));
    expect(assets, contains('assets/images/pokeball.png'));
  });

  test('pré-carga de boot usa allowlist e não varre o bundle', () async {
    const forbiddenPrefixes = [
      'assets/images/pokemon/',
      'assets/images/chars/gen1/',
      'assets/images/trainers/',
    ];
    for (final asset in GamePreloader.uiImages) {
      final path = 'assets/images/$asset';
      for (final prefix in forbiddenPrefixes) {
        expect(path.startsWith(prefix), isFalse, reason: path);
      }
      expect(GamePreloader.isPreloadAllowlisted(path), isTrue, reason: path);
    }
    for (final prefix in forbiddenPrefixes) {
      expect(
        GamePreloader.isPreloadAllowlisted('${prefix}001.png'),
        isFalse,
        reason: prefix,
      );
    }
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final bundled = manifest.listAssets().toSet();
    for (final asset in GamePreloader.uiImages) {
      expect(bundled, contains('assets/images/$asset'), reason: asset);
    }
  });

  testWidgets('splash mostra a pokébola e o aviso de carregamento',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
        debugShowCheckedModeBanner: false, home: BootSplash()));
    expect(find.text('CARREGANDO...'), findsOneWidget);
    final assets = tester
        .widgetList<Image>(find.byType(Image))
        .map((w) => (w.image as AssetImage).assetName);
    expect(assets, contains('assets/images/pokeball.png'));
    await tester.pump();
  });
}
