import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:photo_view/photo_view.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../services/cache_manager.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../utils/open_file.dart';
import '../../widgets/glass.dart';
import '../../widgets/sf_icon.dart';

/// Full-screen image viewer with pinch-zoom (`previewUrl`), plus download /
/// share / open-with actions on a glass bar.
class ImagePreviewScreen extends StatelessWidget {
  final DriveFile file;
  const ImagePreviewScreen({super.key, required this.file});

  @override
  Widget build(BuildContext context) {
    final url = file.previewUrl ?? file.smallUrl ?? file.url;
    final t = GlassTokens.of(context);
    // Dark mode keeps a pure-black stage (photos read best on black); light
    // mode uses the app backdrop with light chrome that follows the theme.
    final stage = t.isDark ? Colors.black : t.bg0;
    return GlassScaffold(
      backgroundColor: stage,
      body: SafeArea(
        child: Column(
          children: [
            // Header lives on the stage, separate from the image area.
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: Row(
                children: [
                  GlassCircleButton('back', size: 44, onTap: () => Navigator.of(context).maybePop()),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: t.ink,
                            height: 1.1,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(formatSize(file.size), style: TextStyle(fontSize: 12, color: t.muted)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  GlassCircleButton('share', size: 40, onTap: () => _shareLink(context)),
                  const SizedBox(width: 6),
                  GlassCircleButton('download', size: 40, onTap: () {
                    final s = context.read<AppState>();
                    final n = s.transfers.enqueueDownloads([file]);
                    if (context.mounted) toast(context, '已加入 $n 个下载任务');
                  }),
                  const SizedBox(width: 6),
                  GlassCircleButton('more', size: 40, onTap: () => _moreSheet(context)),
                ],
              ),
            ),
            // Image content area: gestures and zoom stay inside this card.
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: t.line.withValues(alpha: .5)),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // Blurred cover copy fills the card behind the
                        // contained image, so no letterbox bands show.
                        ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(sigmaX: 36, sigmaY: 36),
                          child: CachedNetworkImage(
                            imageUrl: url,
                            cacheManager: previewCache,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => const SizedBox.shrink(),
                            errorWidget: (_, _, _) => const SizedBox.shrink(),
                          ),
                        ),
                        ColoredBox(color: stage.withValues(alpha: t.isDark ? .55 : .6)),
                        PhotoView(
                          imageProvider: CachedNetworkImageProvider(url, cacheManager: previewCache),
                          backgroundDecoration: const BoxDecoration(color: Colors.transparent),
                          minScale: PhotoViewComputedScale.contained * 0.8,
                          maxScale: PhotoViewComputedScale.covered * 4,
                          loadingBuilder: (_, _) => const Center(
                            child: GlassProgressIndicator.circular(
                              size: 22,
                              strokeWidth: 2,
                              color: AppColors.accent,
                            ),
                          ),
                          errorBuilder: (_, _, _) => Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SfIcon('photo', size: 40, color: t.dim),
                                const SizedBox(height: 10),
                                Text('图片加载失败', style: TextStyle(color: t.muted, fontSize: 14)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Direct system share of the file's share link (top-bar shortcut).
  Future<void> _shareLink(BuildContext context) async {
    try {
      final url = await context.read<AppState>().api.share(file.id);
      if (url.isEmpty) {
        if (context.mounted) toast(context, '获取链接失败');
        return;
      }
      await SharePlus.instance.share(ShareParams(text: url, title: file.name));
    } catch (e) {
      if (context.mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _copyLink(BuildContext context) async {
    try {
      final url = await context.read<AppState>().api.share(file.id);
      if (url.isEmpty) {
        if (context.mounted) toast(context, '获取链接失败');
        return;
      }
      await Clipboard.setData(ClipboardData(text: url));
      if (context.mounted) toast(context, '链接已复制');
    } catch (e) {
      if (context.mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _saveToAlbum(BuildContext context) async {
    toast(context, '正在保存到相册…');
    try {
      await context.read<AppState>().transfers.saveImageToAlbum(file);
      if (context.mounted) toast(context, '已保存到相册');
    } catch (e) {
      if (context.mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  /// 更多 — actions menu; the viewer stays open behind it.
  void _moreSheet(BuildContext context) {
    final t = GlassTokens.of(context);
    showGlassSheet<void>(
      context,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(file.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: t.ink)),
          ),
          const SizedBox(height: 8),
          Container(height: 0.5, color: t.line.withValues(alpha: .35)),
          const SizedBox(height: 4),
          _ShareRow(icon: 'doc', label: '用其他应用打开', onTap: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await openFileWithSystem(context, file);
          }),
          _ShareRow(icon: 'share', label: '分享链接', onTap: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await _shareLink(context);
          }),
          _ShareRow(icon: 'link', label: '复制链接', onTap: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await _copyLink(context);
          }),
          _ShareRow(icon: 'photo', label: '保存到相册', onTap: () async {
            Navigator.of(context, rootNavigator: true).pop();
            await _saveToAlbum(context);
          }),
        ],
      ),
    );
  }
}

class _ShareRow extends StatelessWidget {
  final String icon;
  final String label;
  final Future<void> Function() onTap;
  const _ShareRow({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(width: 22, child: Center(child: SfIcon(icon, size: 19, color: t.ink))),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(fontSize: 15, color: t.ink, height: 1.25))),
          ],
        ),
      ),
    );
  }
}
