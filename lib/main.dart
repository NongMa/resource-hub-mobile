import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/app_state.dart';
import 'services/device.dart';
import 'widgets/glass.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();

  // Draw the Flutter splash right away — startup work must never block the
  // first frame (an unreachable server used to hold a blank screen for 10s+).
  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: state,
      child: const NongMaApp(),
    ),
  );

  // Fire-and-forget: the `/splash` route stays until `state.ready` flips.
  unawaited(LiquidGlassShaders.ensureLoaded().catchError((_) {}));
  unawaited(_bootstrap(state));
}

Future<void> _bootstrap(AppState state) async {
  await Device.init();
  await GlassEngine.init();
  await state.init();
}
