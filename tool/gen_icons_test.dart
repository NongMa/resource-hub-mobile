// Reuses the existing desktop brand icon (desktop/resources/icon.png) and
// derives the Android / iOS launcher icons plus the native splash logo from
// it — no new artwork. Run explicitly with:
//   flutter test tool/gen_icons_test.dart
// It lives outside test/ so the normal suite never rewrites icons.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _source = 'f:/AI Project/resource-hub/desktop/resources/icon.png';

Future<List<int>> _resize(WidgetTester tester, List<int> src, int px) async {
  final bytes = await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(
      Uint8List.fromList(src),
      targetWidth: px,
      targetHeight: px,
    );
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  });
  return bytes!;
}

void main() {
  testWidgets('generate icons from the desktop brand icon', (tester) async {
    final src = File(_source).readAsBytesSync();
    expect(src, isNotEmpty);

    // In-app logo asset (splash / brand rows).
    Directory('assets/images').createSync(recursive: true);
    File('assets/images/app_icon.png').writeAsBytesSync(src);

    // Android legacy launcher icons.
    const android = {
      'mipmap-mdpi': 48,
      'mipmap-hdpi': 72,
      'mipmap-xhdpi': 96,
      'mipmap-xxhdpi': 144,
      'mipmap-xxxhdpi': 192,
    };
    for (final e in android.entries) {
      final png = await _resize(tester, src, e.value);
      File('android/app/src/main/res/${e.key}/ic_launcher.png').writeAsBytesSync(png);
    }

    // Native launch-screen logo.
    final splash = await _resize(tester, src, 192);
    Directory('android/app/src/main/res/drawable-nodpi').createSync(recursive: true);
    File('android/app/src/main/res/drawable-nodpi/launch_logo.png').writeAsBytesSync(splash);

    // iOS app icons — filenames/sizes from AppIcon.appiconset/Contents.json.
    const ios = {
      'Icon-App-20x20@1x.png': 20,
      'Icon-App-20x20@2x.png': 40,
      'Icon-App-20x20@3x.png': 60,
      'Icon-App-29x29@1x.png': 29,
      'Icon-App-29x29@2x.png': 58,
      'Icon-App-29x29@3x.png': 87,
      'Icon-App-40x40@1x.png': 40,
      'Icon-App-40x40@2x.png': 80,
      'Icon-App-40x40@3x.png': 120,
      'Icon-App-60x60@2x.png': 120,
      'Icon-App-60x60@3x.png': 180,
      'Icon-App-76x76@1x.png': 76,
      'Icon-App-76x76@2x.png': 152,
      'Icon-App-83.5x83.5@2x.png': 167,
      'Icon-App-1024x1024@1x.png': 1024,
    };
    const iosDir = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
    for (final e in ios.entries) {
      final png = e.value == 1024 ? src : await _resize(tester, src, e.value);
      File('$iosDir/${e.key}').writeAsBytesSync(png);
    }
    // ignore: avoid_print
    print('icons generated from $_source');
  });
}