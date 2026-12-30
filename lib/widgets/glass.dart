import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../theme/app_theme.dart';
import 'sf_icon.dart';

// ───────────────────────── solid content surfaces ─────────────────────────

/// iOS inset-grouped card used by content cards (settings groups, forms,
/// hero cards). Per the package's surface rules, content inside scrolling
/// lists is a solid opaque surface, never a refractive glass lens.
class SoftCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;

  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 22,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = GlassContainer.card(
      surfaceStyle: GlassSurfaceStyle.solid,
      padding: padding,
      shape: LiquidRoundedSuperellipse(borderRadius: radius),
      child: child,
    );
    if (onTap == null) return card;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: card);
  }
}

/// Primary action button — solid accent capsule built on [GlassButton.custom].
class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final double height;

  const PrimaryButton(
    this.label, {
    super.key,
    this.onPressed,
    this.busy = false,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    return GlassButton.custom(
      onTap: onPressed ?? () {},
      enabled: onPressed != null && !busy,
      width: double.infinity,
      height: height,
      shape: const LiquidRoundedSuperellipse(borderRadius: 14),
      surfaceStyle: GlassSurfaceStyle.solid,
      color: AppColors.accent,
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ───────────────────────── glass controls ─────────────────────────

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
    return GlassIconButton(
      icon: SfIcon(icon, size: size * 0.45, color: color ?? t.ink),
      onPressed: onTap,
      size: size,
      semanticLabel: icon,
    );
  }
}

/// Icon action button — 40px hit box, transparent (no resting glass layer).
class GlassIconAction extends StatelessWidget {
  final String icon;
  final double size;
  final Color? color;
  final VoidCallback? onTap;
  const GlassIconAction(this.icon, {super.key, this.size = 22, this.color, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return GlassIconButton(
      icon: SfIcon(icon, size: size, color: color ?? t.ink),
      onPressed: onTap,
      size: 40,
      style: GlassButtonStyle.transparent,
      semanticLabel: icon,
    );
  }
}

// ───────────────────────── brand ─────────────────────────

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

// ───────────────────────── modal sheets & dialogs ─────────────────────────

/// Bottom sheet — glass action menu by default, or an opaque inset-grouped
/// sheet ([solid] = true) when it hosts form fields and dense content.
Future<T?> showGlassSheet<T>(
  BuildContext context, {
  required Widget child,
  EdgeInsets padding = const EdgeInsets.fromLTRB(16, 44, 16, 16),
  bool dismissible = true,
  bool solid = false,
}) {
  return GlassModalSheet.show<T>(
    context: context,
    useRootNavigator: true,
    detents: const {GlassSheetDetent.fitted},
    dismissible: dismissible,
    isDismissible: dismissible,
    surfaceStyle: solid ? GlassSurfaceStyle.solid : GlassSurfaceStyle.glass,
    suppressInteractionOnChildren: true,
    builder: (sheetContext) {
      final bottomInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      final top = math.max(padding.top, 44.0);
      final content = Padding(
        padding: EdgeInsets.fromLTRB(
          padding.left,
          top,
          padding.right,
          padding.bottom + bottomInset,
        ),
        child: solid
            ? InheritedGlassSurfaceStyle(
                surfaceStyle: GlassSurfaceStyle.solid,
                child: child,
              )
            : child,
      );
      return SafeArea(top: false, child: content);
    },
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
  return GlassModalSheet.show<T>(
    context: context,
    useRootNavigator: true,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    suppressInteractionOnChildren: true,
    builder: (sheetContext) {
      final t = GlassTokens.of(sheetContext);
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            48,
            16,
            16 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: t.muted,
                  ),
                ),
              ),
              GlassGroupedSection(
                surfaceStyle: GlassSurfaceStyle.solid,
                margin: EdgeInsets.zero,
                children: [
                  for (final o in options)
                    GlassListTile(
                      leading: o.icon == null
                          ? null
                          : SizedBox(
                              width: 22,
                              child: Center(
                                child: SfIcon(o.icon!, size: 19, color: t.muted),
                              ),
                            ),
                      title: Text(
                        o.label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: t.ink,
                        ),
                      ),
                      trailing: o.value == selected
                          ? SfIcon('check', size: 17, color: AppColors.accent)
                          : null,
                      onTap: () =>
                          Navigator.of(sheetContext, rootNavigator: true).pop(o.value),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Confirmation dialog — native glass alert via [GlassDialog.show].
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  String confirmLabel = '确定',
  bool danger = false,
}) async {
  final r = await GlassDialog.show<bool>(
    context: context,
    title: title,
    message: message,
    barrierDismissible: true,
    actions: [
      GlassDialogAction(
        label: '取消',
        isCancel: true,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(false),
      ),
      GlassDialogAction(
        label: confirmLabel,
        isPrimary: !danger,
        isDestructive: danger,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(true),
      ),
    ],
  );
  return r == true;
}

/// Glass toast on the root overlay ([GlassToast.show]).
void toast(BuildContext context, String text) {
  GlassToast.show(context, message: text, type: GlassToastType.neutral);
}
