import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class NongMaApp extends StatefulWidget {
  const NongMaApp({super.key});

  @override
  State<NongMaApp> createState() => _NongMaAppState();
}

class _NongMaAppState extends State<NongMaApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildRouter(context.read<AppState>());
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    ThemeMode mode = ThemeMode.system;
    if (state.themeMode == 'dark') mode = ThemeMode.dark;
    if (state.themeMode == 'light') mode = ThemeMode.light;

    final dark = mode == ThemeMode.dark ||
        (mode == ThemeMode.system && MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    final overlay = dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;
    final barColor = dark ? GlassTokens.dark.bg0 : GlassTokens.light.bg0;

    return MaterialApp.router(
      title: 'NongMa Drive',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: mode,
      routerConfig: _router,
      builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: overlay.copyWith(
          statusBarColor: Colors.transparent,
          systemNavigationBarColor: barColor,
          systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        ),
        // No stretch overscroll anywhere: it isolates scrollables into their
        // own compositing layer and blackens any BackdropFilter inside them.
        child: ScrollConfiguration(
          behavior: const MaterialScrollBehavior().copyWith(overscroll: false),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
