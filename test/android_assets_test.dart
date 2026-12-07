import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

(int, int) _pngSize(String path) {
  final bytes = File(path).readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  return (data.getUint32(16), data.getUint32(20));
}

void main() {
  test('ícones da Play Store têm os tamanhos exigidos', () {
    expect(_pngSize('assets/store/icon_512.png'), (512, 512));
    expect(_pngSize('assets/store/feature_1024x500.png'), (1024, 500));
  });

  test('splash Android existe em todas as densidades', () {
    const widths = {
      'mdpi': 200,
      'hdpi': 300,
      'xhdpi': 400,
      'xxhdpi': 600,
      'xxxhdpi': 800,
    };
    for (final e in widths.entries) {
      final path = 'android/app/src/main/res/drawable-${e.key}/splash_logo.png';
      expect(File(path).existsSync(), isTrue, reason: path);
      final (w, h) = _pngSize(path);
      expect(w, e.value, reason: path);
      expect(h, greaterThan(0), reason: path);
    }
  });

  test('ícone adaptativo tem camada monochrome e versão redonda', () {
    const sizes = {
      'mdpi': 108,
      'hdpi': 162,
      'xhdpi': 216,
      'xxhdpi': 324,
      'xxxhdpi': 432,
    };
    for (final e in sizes.entries) {
      final path =
          'android/app/src/main/res/mipmap-${e.key}/ic_launcher_monochrome.png';
      expect(File(path).existsSync(), isTrue, reason: path);
      expect(_pngSize(path), (e.value, e.value), reason: path);
    }
    final v33 =
        File('android/app/src/main/res/mipmap-anydpi-v33/ic_launcher.xml')
            .readAsStringSync();
    expect(v33, contains('@mipmap/ic_launcher_monochrome'));
    expect(
        File('android/app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml')
            .existsSync(),
        isTrue);
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:roundIcon="@mipmap/ic_launcher_round"'));
  });

  test('launch screen usa o logo dedicado', () {
    for (final path in const [
      'android/app/src/main/res/drawable/launch_background.xml',
      'android/app/src/main/res/drawable-v21/launch_background.xml',
    ]) {
      final xml = File(path).readAsStringSync();
      expect(xml, contains('@drawable/splash_logo'), reason: path);
      expect(xml, contains('android:gravity="center"'), reason: path);
    }
  });

  test('splash do Android 12+ usa fundo e ícone do app', () {
    for (final path in const [
      'android/app/src/main/res/values-v31/styles.xml',
      'android/app/src/main/res/values-night-v31/styles.xml',
    ]) {
      final xml = File(path).readAsStringSync();
      expect(xml, contains('@color/splash_background'), reason: path);
      expect(xml, contains('@mipmap/ic_launcher_foreground'), reason: path);
      expect(xml, contains('windowSplashScreenAnimatedIcon'), reason: path);
      expect(xml, contains('windowSplashScreenBackground'), reason: path);
    }
  });

  test('manifest permite retrato e paisagem sem travar orientação', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:label="GPMON"'));
    expect(manifest, isNot(contains('android:screenOrientation')));
    expect(manifest, contains('orientation'));
    expect(manifest, contains('screenSize'));
    expect(manifest, contains('android:launchMode="singleTop"'));
  });
}
