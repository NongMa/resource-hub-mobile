import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'providers/app_state.dart';
import 'services/device.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlassWidgets.initialize();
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
  unawaited(_bootstrap(state));
}

Future<void> _bootstrap(AppState state) async {
  await Device.init();
  await state.init();
}
