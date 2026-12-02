import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/cache_manager.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'sf_icon.dart';

/// Visual classification of a file — icon, label, accent and thumbnail
/// gradient, exactly as the mock's rows / cards colour them.
class FileKind {
  final String icon;
  final String label;
  final Color color;
  final List<Color> thumb;
  const FileKind(this.icon, this.label, this.color, this.thumb);

  static const _photo = FileKind('photo', '图片', AppColors.photo, [Color(0xFF28407A), Color(0xFF16203F)]);
  static const _video = FileKind('video', '视频', AppColors.video, [Color(0xFF3A2A6A), Color(0xFF1D1638)]);
  static const _pdf = FileKind('book', 'PDF', AppColors.pdf, [Color(0xFF5A2A3A), Color(0xFF2A1620)]);
  static const _sheet = FileKind('chart', '表格', AppColors.sheet, [Color(0xFF1F4A3A), Color(0xFF122A20)]);
  static const _archive = FileKind('archive', '压缩包', AppColors.archive, [Color(0xFF4A3A1F), Color(0xFF2A2012)]);
  static const _doc = FileKind('doc', '文档', AppColors.doc, [Color(0xFF2A3A5A), Color(0xFF16203A)]);
  static const _music = FileKind('music', '音频', AppColors.music, [Color(0xFF403060), Color(0xFF201838)]);

  static FileKind of(DriveFile f) {
    final n = f.name.toLowerCase();
    final m = f.mimeType.toLowerCase();
    if (f.isImage) return _photo;
    if (m.startsWith('video') || n.endsWith('.mp4') || n.endsWith('.mov') || n.endsWith('.mkv') || n.endsWith('.webm')) return _video;
    if (n.endsWith('.pdf')) return _pdf;
    if (n.endsWith('.zip') || n.endsWith('.rar') || n.endsWith('.7z') || n.endsWith('.tar') || n.endsWith('.gz')) return _archive;
    if (n.endsWith('.xlsx') || n.endsWith('.xls') || n.endsWith('.csv') || n.endsWith('.numbers')) return _sheet;
    if (m.startsWith('audio') || n.endsWith('.mp3') || n.endsWith('.m4a') || n.endsWith('.wav') || n.endsWith('.flac') || n.endsWith('.aac')) return _music;
    return _doc;
  }

  /// Icon colour — slightly deepened on light backgrounds for contrast.
  Color colorFor(bool dark) => dark ? color : (Color.lerp(color, Colors.black, 0.32) ?? color);

  /// Card thumbnail gradient — the dark mock values, lifted for light mode.
  List<Color> thumbFor(bool dark) => dark
      ? thumb
      : [
          Color.lerp(thumb[0], Colors.white, 0.74)!,
          Color.lerp(thumb[1], Colors.white, 0.66)!,
        ];
}

/// iOS 27 grouped list row — transparent by default, accent tint when
/// selected. Leading tinted glyph, name + meta, trailing "more" button.
class FileTile extends StatelessWidget {
  final DriveFile file;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMore;

  const FileTile({
    super.key,
    required this.file,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onLongPress,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<GlassTokens>()!;
    final kind = FileKind.of(file);
    final meta = '${kind.label} · ${formatSize(file.size)}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: t.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? AppColors.accent : t.line.withValues(alpha: .4), width: selected ? 1.5 : 0.5),
            boxShadow: [BoxShadow(color: t.shadow, blurRadius: 12, offset: const Offset(0, 4))],
          ),
          child: Row(
            children: [
              if (selectionMode) ...[
                CheckCircle(selected: selected, size: 22),
                const SizedBox(width: 12),
              ],
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: kind.color.withValues(alpha: selected ? 0.16 : 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(child: SfIcon(kind.icon, size: 22, color: kind.colorFor(t.isDark))),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      file.name,
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: t.ink, height: 1.25),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: TextStyle(fontSize: 12.5, color: t.muted, height: 1.2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onMore,
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: Center(child: SfIcon('ellipsis', size: 16, color: t.muted)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// `.card` — grid card: image / gradient glyph area + name + size.
/// Content height (84 + 8 + 17 + 2 + 13 = 124) fits inside the 136/152
/// mainAxisExtent — no overflow.
class FileCard extends StatelessWidget {
  final DriveFile file;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const FileCard({
    super.key,
    required this.file,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<GlassTokens>()!;
    final kind = FileKind.of(file);
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: t.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? AppColors.accent : t.line.withValues(alpha: .45), width: selected ? 2 : 0.5),
          boxShadow: [
            BoxShadow(
              color: t.shadow,
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 92,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Thumb(file: file, kind: kind, size: 30, radius: 0),
                  if (selectionMode)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CheckCircle(selected: selected, size: 20, solid: true),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    file.name,
                    style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: t.ink, height: 1.2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatSize(file.size),
                    style: TextStyle(fontSize: 11.5, color: t.muted, height: 1.2),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thumbnail when the file is an image, otherwise the type glyph on its
/// gradient background.
class _Thumb extends StatelessWidget {
  final DriveFile file;
  final FileKind kind;
  final double size;
  final double radius;
  const _Thumb({required this.file, required this.kind, required this.size, this.radius = 11});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final url = file.thumbnailUrl ?? file.smallUrl;
    final glyph = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: kind.thumbFor(dark)),
      ),
      alignment: Alignment.center,
      child: SfIcon(kind.icon, size: size, color: kind.colorFor(dark).withValues(alpha: .95)),
    );
    if (!file.isImage || url == null || url.isEmpty) return glyph;
    return ValueListenableBuilder<int>(
      valueListenable: appCache.version,
      builder: (_, _, _) => CachedNetworkImage(
        imageUrl: url,
        cacheManager: thumbCache,
        fit: BoxFit.cover,
        fadeInDuration: const Duration(milliseconds: 150),
        // Show the type glyph while the thumbnail loads (or fails), never a hole.
        placeholder: (_, _) => glyph,
        errorWidget: (_, _, _) => glyph,
      ),
    );
  }
}

/// Selection mark: outlined circle when off, accent disc + check when on.
class CheckCircle extends StatelessWidget {
  final bool selected;
  final double size;
  final bool solid;
  const CheckCircle({super.key, required this.selected, this.size = 20, this.solid = false});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? AppColors.accent : (solid ? Colors.black.withValues(alpha: .35) : Colors.transparent),
        border: Border.all(
          color: selected ? AppColors.accent : (solid ? Colors.white.withValues(alpha: .8) : AppColors.accent),
          width: 1.5,
        ),
      ),
      child: selected ? Center(child: SfIcon('check', size: size * 0.6, color: Colors.white)) : null,
    );
  }
}
