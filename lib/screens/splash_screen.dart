import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/app_background.dart';
import '../widgets/glass.dart';

/// Branded splash — a soft glow, the logo fading/scaling in, the app name and
/// a slim indeterminate bar while the session boots. Hands off seamlessly to
/// the native launch screen (same backdrop colour + gradient tile).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 800))..forward();
    _fade = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0, .7, curve: Curves.easeOut),
    );
    _scale = Tween<double>(begin: .92, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: const Interval(0, .7, curve: Curves.easeOutBack)),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Scaffold(
      backgroundColor: t.bg0,
      body: AppBackground(
        child: SafeArea(
          child: Stack(
            children: [
              Center(
                child: FadeTransition(
                  opacity: _fade,
                  child: ScaleTransition(
                    scale: _scale,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 148,
                              height: 148,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    AppColors.accent.withValues(alpha: .26),
                                    AppColors.accent.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                            const AppLogo(size: 84),
                          ],
                        ),
                        const SizedBox(height: 22),
                        Text(
                          'NongMa Drive',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            color: t.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text('私有云盘 · 数据自托管', style: TextStyle(fontSize: 13, color: t.muted)),
                        const SizedBox(height: 34),
                        SizedBox(
                          width: 96,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              minHeight: 3,
                              backgroundColor: t.line.withValues(alpha: .6),
                              valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 18,
                child: Text(
                  '安全 · 私有 · 自托管',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: t.dim, letterSpacing: .4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}