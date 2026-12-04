// Generates the README screenshots from device captures, blurring the regions
// that contain real account information (avatar / name / email / nickname).
// Run explicitly with:
//   flutter test tool/mask_screens_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

const _outWidth = 720;

/// Fractional rects (0..1 of the source image) that must be obfuscated.
const _masks = <String, List<Rect>>{
  'profile.png': [
    // Avatar + nickname + email block.
    Rect.fromLTRB(.30, .13, .70, .315),
    // Nickname input value.
    Rect.fromLTRB(.10, .445, .65, .495),
  ],
};

Future<void> _process(WidgetTester tester, String name) async {
  final input = 'tool/screenshots/raw/$name';
  if (!File(input).existsSync()) {
    // ignore: avoid_print
    print('skip $name (missing)');
    return;
  }
  final bytes = File(input).readAsBytesSync();

  await tester.runAsync(() async {
    final codec = await ui.instantiateImageCodec(bytes);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final width = _outWidth;
    final height = (image.height * width / image.width).round();
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);

    final src = ui.Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    final dst = ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
    canvas.drawImageRect(image, src, dst, ui.Paint()..filterQuality = ui.FilterQuality.high);

    for (final m in _masks[name] ?? const <Rect>[]) {
      final r = ui.Rect.fromLTRB(m.left * width, m.top * height, m.right * width, m.bottom * height);
      final s = ui.Rect.fromLTRB(
        m.left * image.width,
        m.top * image.height,
        m.right * image.width,
        m.bottom * image.height,
      );
      final inflatedSrc = ui.Rect.fromLTRB(
        (s.left - 16).clamp(0, image.width.toDouble()),
        (s.top - 16).clamp(0, image.height.toDouble()),
        (s.right + 16).clamp(0, image.width.toDouble()),
        (s.bottom + 16).clamp(0, image.height.toDouble()),
      );
      canvas.save();
      canvas.clipRect(r);
      canvas.drawImageRect(
        image,
        inflatedSrc,
        ui.Rect.fromLTRB(r.left - 32, r.top - 32, r.right + 32, r.bottom + 32),
        ui.Paint()
          ..filterQuality = ui.FilterQuality.medium
          ..imageFilter = ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
      );
      canvas.restore();
    }

    final picture = recorder.endRecording();
    final out = await picture.toImage(width, height);
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    Directory('docs/screenshots').createSync(recursive: true);
    File('docs/screenshots/$name').writeAsBytesSync(data!.buffer.asUint8List());
    // ignore: avoid_print
    print('masked $name');
  });
}

void main() {
  testWidgets('mask README screenshots', (tester) async {
    for (final name in ['files.png', 'transfer.png', 'profile.png']) {
      await _process(tester, name);
    }
  });
}