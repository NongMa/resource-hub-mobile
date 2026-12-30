import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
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
///
/// Pages run edge-to-edge behind the status bar; each page's own
/// [GlassAppBar] handles the top safe area and the iOS 27 scroll-under blur.
class MainShell extends StatefulWidget {
  final Widget child;
  final String location;
  const MainShell({super.key, required this.child, required this.location});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // iOS 26/27 tab bar behaviour: the floating pill minimizes to the selected
  // tab's circle while scrolling down and springs back on scroll up.
  final _minimize = GlassTabBarMinimizeController(
    behavior: GlassBarMinimizeBehavior.onScrollDown,
  );

  @override
  void dispose() {
    _minimize.dispose();
    super.dispose();
  }

  void _selectTab(int i) {
    _minimize.expand();
    if (i == 0) context.go('/home');
    if (i == 1) context.go('/uploads');
    if (i == 2) context.go('/profile');
  }

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final location = widget.location;
    final index = location.startsWith('/uploads')
        ? 1
        : (location.startsWith('/profile') || location.startsWith('/settings') ? 2 : 0);

    if (wide) {
      return GlassScaffold(
        backgroundColor: t.bg0,
        background: const AppBackdrop(),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassSideBar(location: location),
            // The content must be flexible: a Row gives non-flex children
            // unbounded width, which made the page overflow by Infinity.
            Expanded(child: widget.child),
          ],
        ),
      );
    }

    // iOS 27: the floating tab bar yields to the keyboard — fade it out and
    // stop hit-testing while the IME is up, fade back when it dismisses.
    final keyboardUp = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (keyboardVisible.value != keyboardUp) keyboardVisible.value = keyboardUp;

    return GlassScaffold(
      backgroundColor: t.bg0,
      background: const AppBackdrop(),
      bottomEdgeFade: false,
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          _minimize.handleNotification(n);
          return false;
        },
        child: widget.child,
      ),
      bottomBar: AnimatedOpacity(
        opacity: keyboardUp ? 0 : 1,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        child: IgnorePointer(
          ignoring: keyboardUp,
          child: GlassTabBar.minimizable(
            tabs: [
              GlassTab(
                icon: SfIcon('list', size: 24),
                label: '文件',
              ),
              GlassTab(
                icon: _UploadTabIcon(),
                label: '传输',
              ),
              GlassTab(
                icon: SfIcon('person', size: 24),
                label: '我的',
              ),
            ],
            selectedIndex: index,
            onTabSelected: _selectTab,
            minimizeController: _minimize,
            onMinimizedTabTap: _minimize.expand,
            selectedIconColor: AppColors.accent,
            unselectedIconColor: t.muted,
            selectedLabelColor: AppColors.accent,
            unselectedLabelColor: t.muted,
          ),
        ),
      ),
    );
  }
}

/// Transfer tab icon with a live upload-count badge. The tab bar's own
/// `IconTheme` supplies the selected/unselected tint to the inner [SfIcon].
class _UploadTabIcon extends StatelessWidget {
  const _UploadTabIcon();

  @override
  Widget build(BuildContext context) {
    return Selector<AppState, int>(
      selector: (context, s) => s.activeUploads,
      builder: (context, active, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          SfIcon('sort', size: 24),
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
    );
  }
}