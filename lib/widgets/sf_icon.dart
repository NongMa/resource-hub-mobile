import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Renders a bundled SF Symbols SVG as a tinted icon.
///
/// Names are the short asset names under `assets/sf_symbols/`. A small alias
/// table lets call sites use the real SF Symbol name where it differs, and a
/// missing asset falls back to a Material glyph instead of rendering nothing.
class SfIcon extends StatelessWidget {
  final String name;
  final double size;
  final Color? color;

  const SfIcon(this.name, {super.key, this.size = 20, this.color});

  static const _aliases = {
    'arrow.down.to.line': 'download',
    'square.and.arrow.up': 'share',
    'arrow.up.arrow.down': 'sort',
    'sun.max': 'sun',
    'document': 'doc',
    'chevron.right': 'chevron',
    'chevron.left': 'back',
    'arrow.left': 'back',
    'xmark': 'close',
    'person.crop.circle': 'person',
    'plus.circle': 'plus',
    'arrow.clockwise': 'refresh',
    'checkmark': 'check',
    'info.circle': 'info',
    'rectangle.portrait.and.arrow.right': 'logout',
    'folder.badge.arrow.up': 'move',
  };

  static const _fallbacks = {
    'download': Icons.download_rounded,
    'upload': Icons.upload_rounded,
    'share': Icons.ios_share_rounded,
    'sort': Icons.swap_vert_rounded,
    'sun': Icons.light_mode_rounded,
    'moon': Icons.dark_mode_rounded,
    'doc': Icons.description_rounded,
    'chevron': Icons.chevron_right_rounded,
    'back': Icons.arrow_back_ios_new_rounded,
    'close': Icons.close_rounded,
    'person': Icons.person_rounded,
    'plus': Icons.add_rounded,
    'refresh': Icons.refresh_rounded,
    'check': Icons.check_rounded,
    'info': Icons.info_outline_rounded,
    'logout': Icons.logout_rounded,
    'move': Icons.folder_open_rounded,
    'link': Icons.link_rounded,
    'wifi': Icons.wifi_rounded,
    'search': Icons.search_rounded,
    'gear': Icons.settings_rounded,
    'folder': Icons.folder_rounded,
    'grid': Icons.grid_view_rounded,
    'list': Icons.list_rounded,
    'trash': Icons.delete_outline_rounded,
    'more': Icons.more_horiz_rounded,
    'ellipsis': Icons.more_horiz_rounded,
    'camera': Icons.photo_camera_rounded,
    'photo': Icons.image_outlined,
    'video': Icons.movie_outlined,
    'book': Icons.menu_book_outlined,
    'music': Icons.music_note_rounded,
    'archive': Icons.folder_zip_outlined,
    'chart': Icons.bar_chart_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? Theme.of(context).hintColor;
    final asset = _aliases[name] ?? name;
    final fallbackIcon = _fallbacks[asset] ?? Icons.help_outline_rounded;
    return SvgPicture.asset(
      'assets/sf_symbols/$asset.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(c, BlendMode.srcIn),
      errorBuilder: (_, _, _) => Icon(fallbackIcon, size: size * 0.95, color: c),
    );
  }
}
