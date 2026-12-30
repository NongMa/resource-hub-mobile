import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/app_theme.dart';
import 'app_background.dart';
import 'glass.dart';
import 'sf_icon.dart';

/// Shared glass auth card used by login / register / forgot screens.
///
/// Layout: back action → brand row → large title → subtitle → one frosted
/// card holding the form. The title uses the same 28pt large-title rhythm as
/// the signed-in pages so the two halves of the app feel like one product.
class AuthScaffold extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<Widget> children;

  /// Optional content rendered below the form card (secondary links).
  final Widget? footer;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final hasTopBar = context.canPop();
    return GlassScaffold(
      backgroundColor: t.bg0,
      background: const AppBackdrop(),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            const pad = EdgeInsets.fromLTRB(20, 6, 20, 32);
            return SingleChildScrollView(
              padding: pad,
              child: ConstrainedBox(
                // Centre the form on tall screens; fall back to top-aligned
                // scrolling when it no longer fits (small screens / IME up).
                constraints: BoxConstraints(minHeight: constraints.maxHeight - pad.vertical),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hasTopBar) ...[
                      Row(
                        children: [
                          GlassIconAction('back', onTap: () => context.pop()),
                          const Spacer(),
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    const Center(child: AppLogo(size: 56)),
                    const SizedBox(height: 22),
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: t.ink,
                        height: 1.12,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(subtitle, style: TextStyle(fontSize: 13, color: t.muted)),
                    const SizedBox(height: 18),
                    GlassContainer.card(
                      surfaceStyle: GlassSurfaceStyle.solid,
                      shape: const LiquidRoundedSuperellipse(borderRadius: 24),
                      padding: const EdgeInsets.all(18),
                      child: InheritedGlassSurfaceStyle(
                        surfaceStyle: GlassSurfaceStyle.solid,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                    ),
                    if (footer != null) ...[
                      const SizedBox(height: 10),
                      footer!,
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Auth form field — small label above a 50pt field with a leading glyph.
/// Password fields use the package's reveal toggle.
class AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String icon;
  final bool obscure;
  final TextInputType? keyboardType;

  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
  });

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: t.muted)),
        const SizedBox(height: 6),
        GlassTextField(
          controller: controller,
          placeholder: hint,
          obscureText: obscure,
          keyboardType: keyboardType,
          autocorrect: false,
          enableSuggestions: !obscure,
          prefixIcon: SfIcon(icon, size: 17, color: t.muted),
          iconSpacing: 10,
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: const LiquidRoundedRectangle(borderRadius: 12),
          textStyle: TextStyle(fontSize: 15, color: t.ink),
          placeholderStyle: TextStyle(fontSize: 14, color: t.dim),
        ),
      ],
    );
  }
}

/// Footer text link — accent label with a generous tap target.
class AuthFooterLink extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const AuthFooterLink({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text(label, style: TextStyle(fontSize: 14, color: t.accentText)),
      ),
    );
  }
}

/// Wraps a disabled action in a tooltip so it explains why it cannot run.
/// Tapping the disabled control reveals the hint (mobile has no hover).
Widget withDisabledHint({
  required bool enabled,
  String? hint,
  required Widget child,
}) {
  if (enabled || hint == null) return child;
  return Tooltip(
    message: hint,
    triggerMode: TooltipTriggerMode.tap,
    child: child,
  );
}

/// Inline error banner used under auth forms.
class AuthError extends StatelessWidget {
  final String text;
  const AuthError(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.red.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(Icons.error_outline_rounded, size: 16, color: AppColors.red),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 13, color: AppColors.red, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

/// 60-second countdown email-code field.
class EmailCodeField extends StatefulWidget {
  final TextEditingController controller;
  final Future<String?> Function() send;
  final String label;

  /// Disables the send button (e.g. server address not configured).
  final bool enabled;

  /// Tooltip shown when [enabled] is false.
  final String? disabledHint;

  const EmailCodeField({
    super.key,
    required this.controller,
    required this.send,
    this.label = '邮箱验证码',
    this.enabled = true,
    this.disabledHint,
  });

  @override
  State<EmailCodeField> createState() => _EmailCodeFieldState();
}

class _EmailCodeFieldState extends State<EmailCodeField> {
  int _countdown = 0;
  bool _sending = false;

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.label, style: TextStyle(fontSize: 12, color: t.muted)),
        const SizedBox(height: 6),
        SizedBox(
          height: 50,
          child: Row(
            children: [
              Expanded(
                child: GlassTextField(
                  controller: widget.controller,
                  placeholder: '6 位验证码',
                  keyboardType: TextInputType.number,
                  inputFormatters: [LengthLimitingTextInputFormatter(6)],
                  prefixIcon: SfIcon('check', size: 17, color: t.muted),
                  iconSpacing: 10,
                  height: 50,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: const LiquidRoundedRectangle(borderRadius: 12),
                  textStyle: TextStyle(fontSize: 15, color: t.ink),
                  placeholderStyle: TextStyle(fontSize: 14, color: t.dim),
                ),
              ),
              const SizedBox(width: 8),
              withDisabledHint(
                enabled: widget.enabled,
                hint: widget.disabledHint,
                child: GlassButton.custom(
                  onTap: () async {
                    setState(() => _sending = true);
                    final err = await widget.send();
                    if (!context.mounted) return;
                    setState(() {
                      _sending = false;
                      if (err == null) _countdown = 60;
                    });
                    if (err != null) {
                      toast(context, err);
                    } else {
                      toast(context, '验证码已发送');
                      _tick();
                    }
                  },
                  enabled: widget.enabled && _countdown == 0 && !_sending,
                  width: 76,
                  height: 50,
                  shape: const LiquidRoundedSuperellipse(borderRadius: 12),
                  surfaceStyle: GlassSurfaceStyle.solid,
                  color: AppColors.accent,
                  child: Text(
                    _countdown > 0 ? '$_countdown s' : '发送',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _tick() async {
    while (_countdown > 0 && mounted) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      setState(() => _countdown--);
    }
  }
}
