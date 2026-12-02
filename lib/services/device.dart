import 'dart:io';

import 'package:flutter/services.dart';

/// Native device facts the glass renderer needs to pick a safe path.
class Device {
  Device._();

  /// `Build.VERSION.SDK_INT` on Android, `0` elsewhere / unknown.
  static int androidSdk = 0;

  static bool get isAndroid => Platform.isAndroid;
  static bool get isApple => Platform.isIOS || Platform.isMacOS;

  static const _channel = MethodChannel('nongma/device');

  static Future<void> init() async {
    if (!Platform.isAndroid) return;
    try {
      androidSdk = await _channel.invokeMethod<int>('sdkInt') ?? 0;
    } catch (_) {
      androidSdk = 0;
    }
  }
}
