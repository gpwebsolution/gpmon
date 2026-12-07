import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _versionPattern = RegExp(
  r'^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$',
  multiLine: true,
);

String _pubspec() => File('pubspec.yaml').readAsStringSync();

RegExpMatch _version() {
  final match = _versionPattern.firstMatch(_pubspec());
  expect(match, isNotNull,
      reason: 'pubspec.yaml deve ter version: X.Y.Z+build');
  return match!;
}

void main() {
  test('pubspec define versão semântica e build code positivo', () {
    final version = _version();
    final build = int.parse(version.group(4)!);
    expect(build, greaterThan(0));
    expect(version.group(1), isNotEmpty);
    expect(version.group(2), isNotEmpty);
    expect(version.group(3), isNotEmpty);
  });

  test('CHANGELOG e Gradle acompanham a versão do pubspec', () {
    final version = _version();
    final semver =
        '${version.group(1)}.${version.group(2)}.${version.group(3)}';
    final build = version.group(4)!;

    final changelog = File('CHANGELOG.md').readAsStringSync();
    expect(changelog, contains('## [$semver]'));
    expect(changelog, contains('Build Android: `$build`'));

    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('versionCode = flutter.versionCode'));
    expect(gradle, contains('versionName = flutter.versionName'));
  });
}
