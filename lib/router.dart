import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';
import 'package:provider/provider.dart';

import 'providers/app_state.dart';
import 'providers/keyboard_state.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/settings/change_password_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/transfer/transfer_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/app_background.dart';
import 'widgets/sf_icon.dart';
import 'widgets/side_bar.dart';

final rootNavigatorKey = GlobalKey<NavigatorState>();

GoRouter buildRouter(AppState state) => GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '/splash',
      redirect: (context, goto) {
        final at = goto.matchedLocation;
        if (!state.ready) return at == '/splash' ? null : '/splash';
        if (at == '/splash') return state.loggedIn ? '/home' : '/login';
        if (!state.loggedIn && at != '/login' && at != '/register' && at != '/forgot') {
          return '/login';
        }
        if (state.loggedIn && (at == '/login' || at == '/register' || at == '/forgot')) {
          return '/home';
        }
        return null;
      },
      refreshListenable: state,
      routes: [
        GoRoute(path: '/splash', pageBuilder: (c, s) => _fade(c, s, const SplashScreen())),
        GoRoute(path: '/login', pageBuilder: (c, s) => _fade(c, s, const LoginScreen())),
        GoRoute(path: '/register', pageBuilder: (c, s) => _fade(c, s, const RegisterScreen())),
        GoRoute(path: '/forgot', pageBuilder: (c, s) => _fade(c, s, const ForgotPasswordScreen())),
        // Settings is a pushed secondary page — outside the ShellRoute so it
        // has no tab bar (iOS navigation stack).
        GoRoute(path: '/settings', pageBuilder: (c, s) => _fade(c, s, const SettingsScreen())),
        GoRoute(path: '/password', pageBuilder: (c, s) => _fade(c, s, const ChangePasswordScreen())),
        ShellRoute(
          // A path-less ShellRoute's `matchedLocation` is just "/"; the full
          // location lives on `uri`. Tab highlight + sidebar depend on it.
          builder: (context, state, child) => MainShell(location: state.uri.path, child: child),
          routes: [
            GoRoute(path: '/home', pageBuilder: (c, s) => _instant(c, s, const HomeScreen())),
            GoRoute(path: '/uploads', pageBuilder: (c, s) => _instant(c, s, const TransferScreen())),
            GoRoute(path: '/profile', pageBuilder: (c, s) => _instant(c, s, const ProfileScreen())),
          ],
        ),
      ],
    );

/// Tab switching uses an instant page swap. A cross-fade keeps two glass
/// pages alive at once; their lenses re-sample the backdrop every frame and
/// that reads as a flicker. The shell's backdrop and tab bar stay untouched.
Page<void> _instant(BuildContext context, GoRouterState state, Widget child) =>
    NoTransitionPage<void>(key: state.pageKey, child: child);

/// A short cross-fade for non-shell auth screens (no floating glass overlay).
Page<void> _fade(BuildContext context, GoRouterState state, Widget child) =>
    CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );

/// The signed-in shell: gradient backdrop, the current page, and the floating
/// glass tab bar (phone) or the glass sidebar (iPad / wide).
class MainShell extends StatelessWidget {
  final Widget child;
  final String location;
  const MainShell({super.key, required this.child, required this.location});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final index = location.startsWith('/uploads')
        ? 1
        : (location.startsWith('/profile') || location.startsWith('/settings') ? 2 : 0);

    if (wide) {
      return Scaffold(
        extendBody: true,
        backgroundColor: t.bg0,
        body: AppBackground(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GlassSideBar(location: location),
              // The content must be flexible: a Row gives non-flex children
              // unbounded width, which made the page overflow by Infinity.
              Expanded(child: SafeArea(child: child)),
            ],
          ),
        ),
      );
    }

    // iOS 27: the floating tab bar yields to the keyboard — fade it out and
    // stop hit-testing while the IME is up, fade back when it dismisses.
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (keyboardVisible.value != keyboardUp) keyboardVisible.value = keyboardUp;

    return Scaffold(
      extendBody: true,
      backgroundColor: t.bg0,
      body: AppBackground(
        child: Stack(
          children: [
            Positioned.fill(child: SafeArea(bottom: false, child: child)),
            AnimatedOpacity(
              opacity: keyboardUp ? 0 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: IgnorePointer(
                ignoring: keyboardUp,
                child: _PhoneTabBar(index: index),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhoneTabBar extends StatelessWidget {
  final int index;
  const _PhoneTabBar({required this.index});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);

    final List<LiquidGlassTabBarItem> tabItems = [
      LiquidGlassTabBarItem(
        label: '文件',
        iconBuilder: (_, g) => SfIcon('list', size: g.size, color: g.color),
      ),
      LiquidGlassTabBarItem(
        label: '传输',
        iconBuilder: (_, g) => Selector<AppState, int>(
          selector: (context, s) => s.activeUploads,
          builder: (context, active, _) => Stack(
            clipBehavior: Clip.none,
            children: [
              SfIcon('sort', size: g.size, color: g.color),
              if (active > 0)
                Positioned(
                  right: -9,
                  top: -5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Text(
                      active > 99 ? '99+' : '$active',
                      style: const TextStyle(
                        fontSize: 9,
                        height: 1.3,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      LiquidGlassTabBarItem(
        label: '我的',
        iconBuilder: (_, g) => SfIcon('person', size: g.size, color: g.color),
      ),
    ];

    return LiquidGlassTabBar(
      items: tabItems,
      selectedIndex: index,
      onChanged: (i) {
        if (i == 0) context.go('/home');
        if (i == 1) context.go('/uploads');
        if (i == 2) context.go('/profile');
      },
      itemStyle: LiquidGlassTabItemStyle(
        selectedColor: AppColors.accent,
        unselectedColor: t.muted,
        iconSize: 22,
        labelFontSize: 12,
        axis: Axis.vertical,
        iconLabelGap: 4,
      ),
      pillStyle: LiquidGlassTabPillStyle(
        mode: LiquidGlassPillMode.impellerOnly,
        animated: true,
        // Default pill is a light grey (0x46AEAEB2) tuned for light mode; on
        // the dark bar it reads as a bright white slab. Tint it accent-blue.
        color: t.isDark ? const Color(0x335B8CFF) : const Color(0x46AEAEB2),
      ),
      style: LiquidGlassStyle(
        shape: LiquidGlassShape.continuousRoundedRectangle(cornerRadius: 22),
        specular: LiquidGlassLight.specular(thickness: 6.5, intensity: 1.7, spread: 0.6),
        glow: LiquidGlassLight.glow(angle: 129, thickness: 10, intensity: 0.9),
        refractionIndex: 1.08,
        refractionWidth: 22,
        dispersion: 1.6,
        saturation: 1.7,
        blur: 14,
        // Light: white frosted glass. Dark: a deep ink tint so the bar reads as
        // dark glass instead of a bright white slab on the dark backdrop.
        color: t.isDark ? const Color(0x59121A2E) : const Color(0x73FFFFFF),
        shadow: LiquidGlassShadow(blur: 28, opacity: t.isDark ? 0.42 : 0.16),
        liteGlass: false,
      ),
      width: MediaQuery.sizeOf(context).width - 28,
      height: 60,
      alignment: Alignment.bottomCenter,
      joinBatch: true,
    );
  }
}