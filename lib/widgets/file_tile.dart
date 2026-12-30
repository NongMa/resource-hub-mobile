import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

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

/// iOS 27 inset-grouped list row. Rows stack inside one [SoftCard] group, so
/// the row itself is transparent; [first]/[last] round the top/bottom corners
/// to the group, and a hairline [separator] sits between rows, inset to the
/// text's leading edge (the iOS convention).
class FileTile extends StatelessWidget {
  final DriveFile file;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMore;
  final bool first;
  final bool last;
  final bool separator;

  const FileTile({
    super.key,
    required this.file,
    required this.selected,
    required this.selectionMode,
    required this.onTap,
    required this.onLongPress,
    required this.onMore,
    this.first = false,
    this.last = false,
    this.separator = false,
  });

  static const double _radius = 22;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).extension<GlassTokens>()!;
    final kind = FileKind.of(file);
    final meta = '${kind.label} · ${formatSize(file.size)}';
    const checkSpace = 34.0; // 22 circle + 12 gap
    final radius = Radius.circular(_radius);
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: first ? radius : Radius.zero,
        bottom: last ? radius : Radius.zero,
      ),
      // Sits inside the list's own DecoratedSliver group surface; the
      // ClipRRect above rounds the group's top/bottom corners.
      child: Material(
        elevation: 0,
        color: selected
            ? Color.alphaBlend(
                AppColors.accent.withValues(alpha: t.isDark ? 0.22 : 0.10),
                t.group,
              )
            : t.group,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          splashFactory: NoSplash.splashFactory,
          highlightColor: t.ink.withValues(alpha: 0.05),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(14, 11, 6, 11),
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
                        color: kind.color.withValues(alpha: t.isDark ? 0.18 : 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: SfIcon(kind.icon, size: 22, color: kind.colorFor(t.isDark)),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            file.name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              color: t.ink,
                              height: 1.25,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            meta,
                            style: TextStyle(fontSize: 13, color: t.muted, height: 1.2),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onMore,
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Center(child: SfIcon('ellipsis', size: 17, color: t.muted)),
                      ),
                    ),
                  ],
                ),
              ),
              // iOS separator: leading edge aligned with the title text.
              if (separator)
                Padding(
                  padding: EdgeInsets.only(left: 14 + (selectionMode ? checkSpace : 0) + 44 + 14),
                  child: Container(height: 0.5, color: t.line.withValues(alpha: t.isDark ? 0.6 : 0.9)),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// iOS 27 photo-library-style grid tile: a rounded squircle thumbnail with the
/// name and size sitting underneath on the page background — no card chrome,
/// no shadow. Selection tints the tile and shows a check in the corner.
class FileCard extends StatelessWidget {
  final DriveFile file;
  final bool selected;
  final bool selectionMode;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMore;

  const FileCard({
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
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: AnimatedScale(
              scale: selected ? 0.96 : 1,
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: _Thumb(file: file, kind: kind, size: 34, radius: 0),
                  ),
                  // Selection veil — accent tint over the whole thumbnail.
                  AnimatedOpacity(
                    opacity: selected ? 1 : 0,
                    duration: const Duration(milliseconds: 150),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.accent, width: 2),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: selectionMode
                        ? CheckCircle(selected: selected, size: 22, solid: true)
                        : _CardMoreButton(onTap: onMore),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: t.ink,
                    height: 1.2,
                    letterSpacing: -0.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  formatSize(file.size),
                  style: TextStyle(fontSize: 12, color: t.muted, height: 1.2),
                ),
              ],
            ),
          ),
        ],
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
      builder: (_, _, _) => Stack(
        fit: StackFit.expand,
        children: [
          // Type-coloured gradient base: transparent image margins blend into
          // the tile colour instead of showing the card's white background.
          // (A blurred duplicate was tried here but a per-item GPU blur made
          // scrolling janky; a flat gradient is effectively free.)
          glyph,
          CachedNetworkImage(
            imageUrl: url,
            cacheManager: thumbCache,
            fit: BoxFit.cover,
            fadeInDuration: const Duration(milliseconds: 150),
            // While loading, the gradient glyph underneath acts as the
            // placeholder.
            placeholder: (_, _) => const SizedBox.shrink(),
            errorWidget: (_, _, _) => const SizedBox.shrink(),
            imageBuilder: (_, provider) => _AlphaCropImage(cacheKey: url, provider: provider),
          ),
        ],
      ),
    );
  }
}

/// Draws a network image cover-scaled from its **alpha bounding box**, so
/// transparent margins baked into a PNG (icons, cut-outs) are cropped away
/// and only real content fills the thumbnail. Bounds are computed once per
/// URL and cached.
class _AlphaCropImage extends StatefulWidget {
  final String cacheKey;
  final ImageProvider provider;
  const _AlphaCropImage({required this.cacheKey, required this.provider});

  @override
  State<_AlphaCropImage> createState() => _AlphaCropImageState();
}

class _AlphaCropImageState extends State<_AlphaCropImage> {
  static final Map<String, Rect> _crops = {};
  static const int _maxEntries = 400;

  ImageStream? _stream;
  ImageStreamListener? _listener;
  ui.Image? _image;
  Rect? _src;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  void _resolve() {
    final stream = widget.provider.resolve(createLocalImageConfiguration(context));
    if (_stream?.key == stream.key) return;
    if (_stream != null && _listener != null) _stream!.removeListener(_listener!);
    _stream = stream;
    _listener = ImageStreamListener(_onImage, onError: (_, _) {});
    stream.addListener(_listener!);
  }

  Future<void> _onImage(ImageInfo info, bool synchronousCall) async {
    final image = info.image;
    final full = Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble());
    var crop = _crops[widget.cacheKey];
    if (crop == null) {
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data != null) {
          crop = _alphaBounds(data.buffer.asUint8List(), image.width, image.height);
        }
      } catch (_) {}
      crop ??= full;
      if (_crops.length >= _maxEntries) _crops.remove(_crops.keys.first);
      _crops[widget.cacheKey] = crop;
    }
    if (!mounted) return;
    setState(() {
      _image = image;
      _src = crop;
    });
  }

  @override
  void dispose() {
    if (_stream != null && _listener != null) _stream!.removeListener(_listener!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_image == null || _src == null) return const SizedBox.expand();
    // ClipRect is required: cover-scaling paints a destination rect larger
    // than the box on one axis, which would otherwise bleed over the card's
    // name/size text below the thumbnail.
    return ClipRect(
      child: SizedBox.expand(
        child: CustomPaint(painter: _AlphaCropPainter(_image!, _src!)),
      ),
    );
  }
}

Rect? _alphaBounds(Uint8List pixels, int w, int h) {
  var minX = w, minY = h, maxX = -1, maxY = -1;
  for (var y = 0; y < h; y++) {
    final row = y * w * 4;
    for (var x = 0; x < w; x++) {
      if (pixels[row + x * 4 + 3] > 8) {
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
  }
  if (maxX < 0) return null;
  final padX = math.max(1, (w * .005).round());
  final padY = math.max(1, (h * .005).round());
  return Rect.fromLTRB(
    (minX - padX).clamp(0, w - 1).toDouble(),
    (minY - padY).clamp(0, h - 1).toDouble(),
    (maxX + 1 + padX).clamp(1, w).toDouble(),
    (maxY + 1 + padY).clamp(1, h).toDouble(),
  );
}

class _AlphaCropPainter extends CustomPainter {
  final ui.Image image;
  final Rect src;
  _AlphaCropPainter(this.image, this.src);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || src.isEmpty) return;
    final scale = math.max(size.width / src.width, size.height / src.height);
    final dst = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: src.width * scale,
      height: src.height * scale,
    );
    canvas.drawImageRect(image, src, dst, Paint()..filterQuality = FilterQuality.medium);
  }

  @override
  bool shouldRepaint(covariant _AlphaCropPainter old) => old.image != image || old.src != src;
}

/// Small translucent "more" affordance over a grid thumbnail. Replaced by
/// [CheckCircle] while the grid is in selection mode.
class _CardMoreButton extends StatelessWidget {
  final VoidCallback onTap;
  const _CardMoreButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: .30),
          shape: BoxShape.circle,
        ),
        child: const Center(child: SfIcon('ellipsis', size: 15, color: Colors.white)),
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
    // Over a thumbnail (`solid`), the unchecked mark is a translucent white
    // glass disc rather than a dark blob — it reads on both light and dark
    // images and matches the accent ring used on list rows.
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected
            ? AppColors.accent
            : (solid ? Colors.white.withValues(alpha: .30) : Colors.transparent),
        border: Border.all(
          color: selected
              ? AppColors.accent
              : (solid ? Colors.white.withValues(alpha: .92) : AppColors.accent),
          width: solid && !selected ? 2 : 1.5,
        ),
        boxShadow: solid && !selected
            ? [BoxShadow(color: Colors.black.withValues(alpha: .22), blurRadius: 6, offset: const Offset(0, 1))]
            : null,
      ),
      child: selected ? Center(child: SfIcon('check', size: size * 0.6, color: Colors.white)) : null,
    );
  }
}
