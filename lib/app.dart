import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'router.dart';
import 'theme/app_theme.dart';

/// Bouncing (rubber-band) scroll physics on every platform, with the
/// Material overscroll glow/stretch suppressed so glass lenses keep working.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());

  @override
  Widget buildOverscrollIndicator(
          BuildContext context, Widget child, ScrollableDetails details) =>
      child;
}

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

    return LiquidGlassWidgets.wrap(
      adaptiveQuality: true,
      respectSystemAccessibility: true,
      brightnessResolver: Theme.maybeBrightnessOf,
      theme: const GlassThemeData.ios27(),
      child: MaterialApp.router(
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
            systemNavigationBarIconBrightness:
                dark ? Brightness.light : Brightness.dark,
          ),
          // iOS-style rubber-band scrolling everywhere, but without the
          // stretch/glow indicator (it isolates scrollables into their own
          // compositing layer and blackens any BackdropFilter inside them).
          child: ScrollConfiguration(
            behavior: const AppScrollBehavior(),
            // GlassScaffold sits on CupertinoPageScaffold, which (unlike
            // Material's Scaffold) provides no DefaultTextStyle — unstyled
            // Text would fall back to the yellow double-underline error style.
            child: DefaultTextStyle(
              style: (Theme.of(context).textTheme.bodyMedium ?? const TextStyle())
                  .copyWith(
                    color: dark
                        ? GlassTokens.dark.ink
                        : GlassTokens.light.ink,
                    decoration: TextDecoration.none,
                  ),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
