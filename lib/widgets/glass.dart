import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:liquid_glass_easy/liquid_glass_easy.dart';

import '../services/device.dart';
import '../theme/app_theme.dart';
import 'sf_icon.dart';

/// Picks the renderer path for every lens.
///
/// * Impeller (all iOS/macOS, Android ≥ 10): the real shader — refraction of
///   the live backdrop.
/// * Skia (old Android such as the API-21 test device): lite glass — a
///   `BackdropFilter` frost + tint + painted rim.
class GlassEngine {
  GlassEngine._();

  static bool useShader = false;
  static bool get lite => !useShader;

  static Future<void> init() async {
    bool ok;
    if (Device.isApple) {
      ok = true;
    } else if (Device.isAndroid) {
      ok = Device.androidSdk >= 29 && ui.ImageFilter.isShaderFilterSupported;
    } else {
      ok = ui.ImageFilter.isShaderFilterSupported;
    }
    useShader = ok;
    LiquidGlassEngine.liteGlassOnSkia = true;
  }
}

/// Base lens style. `strong` is reserved for floating chrome (bars, sheets),
/// `false` for soft content surfaces.
LiquidGlassStyle glassStyle(
  BuildContext context, {
  double radius = 22,
  double blur = 12,
  bool strong = false,
  Color? color,
  bool shadow = true,
}) {
  final t = GlassTokens.of(context);
  return LiquidGlassStyle(
    shape: LiquidGlassShape.continuousRoundedRectangle(cornerRadius: radius),
    specular: LiquidGlassLight.specular(
      thickness: strong ? 6.5 : 4,
      intensity: strong ? 1.7 : 1.1,
      spread: strong ? 0.6 : 0.45,
    ),
    glow: LiquidGlassLight.glow(
      angle: 129,
      thickness: strong ? 10 : 6,
      intensity: strong ? 0.9 : 0.45,
    ),
    refractionIndex: strong ? 1.08 : 1.03,
    refractionWidth: strong ? 22 : 12,
    dispersion: strong ? 1.6 : 0.9,
    saturation: strong ? 1.7 : 1.25,
    blur: blur,
    color: color ?? t.glass,
    shadow: shadow
        ? LiquidGlassShadow(blur: strong ? 28 : 18, opacity: t.isDark ? 0.3 : 0.12)
        : null,
    liteGlass: GlassEngine.lite,
  );
}

bool? get _impellerBackdrop => GlassEngine.useShader ? null : false;

// ───────────────────────── glass surfaces ─────────────────────────

/// Frosted grouped surface used by cards, sheets and settings groups.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? fill;
  final Color? borderColor;
  final VoidCallback? onTap;
  final double strokeWidth;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.fill,
    this.borderColor,
    this.onTap,
    this.strokeWidth = 1,
  });

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    // Content cards are plain frosted surfaces, not live glass lenses: a
    // lens re-samples the backdrop every frame and made long lists (settings,
    // forms) visibly janky while scrolling. A near-opaque fill + hairline
    // border keeps the same look at effectively zero per-frame cost.
    Widget card = Container(
      decoration: BoxDecoration(
        color: fill ?? (t.isDark ? const Color(0xE61D1F25) : const Color(0xF2FFFFFF)),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: borderColor ?? t.line.withValues(alpha: .5),
          width: borderColor != null ? strokeWidth : 0.5,
        ),
        boxShadow: [
          BoxShadow(color: t.shadow, blurRadius: 14, offset: const Offset(0, 4)),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return card;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: card,
    );
  }
}

/// Floating nav bar — glass capsule with the page title / actions.
class GlassAppBar extends StatelessWidget {
  final Widget? leading;
  final String? title;
  final Widget? titleWidget;
  final List<Widget> actions;
  final VoidCallback? onBack;
  final bool showBack;

  const GlassAppBar({
    super.key,
    this.leading,
    this.title,
    this.titleWidget,
    this.actions = const [],
    this.onBack,
    this.showBack = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
      child: GlassPanel(
        radius: 22,
        blur: 13,
        padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
        child: Row(
          children: [
            if (showBack) _iconBtn(context, Icons.arrow_back_ios_new_rounded, onBack ?? () => Navigator.of(context).maybePop()),
            if (leading != null) ...[leading!, const SizedBox(width: 8)],
            if (titleWidget != null)
              titleWidget!
            else if (title != null)
              Expanded(
                child: Text(
                  title!,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: GlassTokens.of(context).ink),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ...actions,
          ],
        ),
      ),
    );
  }

  Widget _iconBtn(BuildContext context, IconData icon, VoidCallback? onTap) {
    final t = GlassTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 20, color: t.ink),
      ),
    );
  }
}

/// Round glass icon button.
class GlassCircleButton extends StatelessWidget {
  final String icon;
  final double size;
  final Color? color;
  final VoidCallback? onTap;
  const GlassCircleButton(this.icon, {super.key, this.size = 36, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(size / 2),
      child: LiquidGlassLens(
        style: glassStyle(context, radius: size / 2, blur: 7, color: t.glass, shadow: false),
        useImpellerBackdrop: _impellerBackdrop,
        child: SizedBox(
          width: size,
          height: size,
          child: Center(child: SfIcon(icon, size: size * 0.45, color: color ?? t.ink)),
        ),
      ),
    );
  }
}

/// Icon action button — 40px hit box, no lens (small touch target).
class GlassIconAction extends StatelessWidget {
  final String icon;
  final double size;
  final Color? color;
  final VoidCallback? onTap;
  const GlassIconAction(this.icon, {super.key, this.size = 22, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 40,
        height: 40,
        child: Center(child: SfIcon(icon, size: size, color: color ?? t.ink)),
      ),
    );
  }
}

/// Liquid-glass pill chip.
class GlassChip extends StatelessWidget {
  final String label;
  final String? icon;
  final bool active;
  final VoidCallback? onTap;
  const GlassChip(this.label, {super.key, this.icon, this.active = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: LiquidGlassLens(
        style: glassStyle(
          context,
          radius: 16,
          blur: 8,
          strong: active,
          color: active ? t.glass : t.glass2.withValues(alpha: .72),
          shadow: false,
        ),
        useImpellerBackdrop: _impellerBackdrop,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                SfIcon(icon!, size: 16, color: active ? AppColors.accent : t.ink),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? AppColors.accent : t.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// iOS switch — 51×31 with 27px knob.
class GlassSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  const GlassSwitch({super.key, required this.value, this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Semantics(
      toggled: value,
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          width: 51,
          height: 31,
          decoration: BoxDecoration(
            color: value ? AppColors.accent : t.switchTrack,
            borderRadius: BorderRadius.circular(31),
          ),
          child: AnimatedAlign(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 27,
              height: 27,
              margin: const EdgeInsets.all(2),
              decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            ),
          ),
        ),
      ),
    );
  }
}

/// App logo tile — the shared brand mark from the desktop app
/// (companion `desktop/resources/icon.png`, generated into `assets/images`).
class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.18),
        child: Transform.scale(
          // The source icon carries transparent margins; scale the rounded
          // tile up so it fills this box exactly instead of floating small.
          scale: 1.25,
          child: Image.asset('assets/images/app_icon.png', fit: BoxFit.cover),
        ),
      ),
    );
  }
}

/// Section title — small caps label.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      child: Row(
        children: [
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: t.muted,
              letterSpacing: 0.4,
            ),
          ),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

/// Frosted modal sheet.
Future<T?> showGlassSheet<T>(
  BuildContext context, {
  required Widget child,
  EdgeInsets padding = const EdgeInsets.fromLTRB(16, 16, 16, 16),
  bool dismissible = true,
}) {
  final t = GlassTokens.of(context);
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    isDismissible: dismissible,
    enableDrag: dismissible,
    builder: (sheetContext) => Padding(
      // Lift the sheet above the IME so text fields inside stay visible.
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: GlassPanel(
            radius: 28,
            blur: 28,
            strong: true,
            // Near-opaque surface: popups must stay legible over any backdrop.
            // A faint translucency keeps the frosted edge without letting the
            // page behind bleed through the content.
            tint: t.isDark ? const Color(0xF0141A32) : const Color(0xF5FFFFFF),
            padding: padding,
            child: child,
          ),
        ),
      ),
    ),
  );
}

/// Glass option list — iOS action sheet style.
class GlassOption<T> {
  final T value;
  final String label;
  final String? icon;
  const GlassOption(this.value, this.label, {this.icon});
}

Future<T?> showGlassOptions<T>(
  BuildContext context, {
  required String title,
  required List<GlassOption<T>> options,
  T? selected,
}) {
  return showGlassSheet<T>(
    context,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        for (final o in options) _OptionRow(label: o.label, icon: o.icon, selected: o.value == selected, onTap: () => Navigator.of(context, rootNavigator: true).pop(o.value)),
      ],
    ),
  );
}

class _OptionRow extends StatelessWidget {
  final String label;
  final String? icon;
  final bool selected;
  final VoidCallback onTap;
  const _OptionRow({required this.label, this.icon, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (icon != null) ...[
              // Fixed icon column so every glyph shares one optical centre
              // regardless of its own aspect ratio.
              SizedBox(width: 22, child: Center(child: SfIcon(icon!, size: 19, color: t.muted))),
              const SizedBox(width: 12),
            ],
            Expanded(child: Text(label, style: const TextStyle(fontSize: 16, height: 1.25))),
            if (selected) ...[
              const SizedBox(width: 8),
              const SizedBox(width: 20, child: Center(child: SfIcon('check', size: 17, color: AppColors.accent))),
            ],
          ],
        ),
      ),
    );
  }
}

/// Confirmation dialog — iOS alert style.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = '确定',
  bool danger = false,
}) async {
  final r = await showDialog<bool>(
    context: context,
    useRootNavigator: true,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: AppColors.red)
              : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return r == true;
}

void toast(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

// ───────────────────────── core glass surface ─────────────────────────

/// One floating liquid-glass surface — bars, search, batch bar, sheets.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? tint;
  final double? blur;
  final bool strong;
  final bool shadow;
  final bool border;
  final double? width;
  final double? height;
  final bool shrinkWrap;
  final VoidCallback? onTap;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 22,
    this.tint,
    this.blur,
    this.strong = false,
    this.shadow = true,
    this.border = true,
    this.width,
    this.height,
    this.shrinkWrap = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final lens = LiquidGlassLens(
      style: glassStyle(
        context,
        radius: radius,
        blur: blur ?? (strong ? 20 : 12),
        strong: strong,
        color: tint ?? t.glass,
        shadow: shadow,
      ),
      useImpellerBackdrop: _impellerBackdrop,
      child: Padding(padding: padding, child: child),
    );
    // By default fill the parent width; with shrinkWrap (e.g. inside a Row)
    // size to the child instead of eating all the space.
    Widget box = SizedBox(
      width: shrinkWrap ? null : (width ?? double.infinity),
      height: height,
      child: lens,
    );
    if (border) {
      box = Container(
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius.clamp(0, 999)),
          border: Border.all(color: t.line.withValues(alpha: .5)),
        ),
        child: box,
      );
    }
    if (onTap == null) return box;
    return GestureDetector(onTap: onTap, child: box);
  }
}
