import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import 'glass.dart';
import 'sf_icon.dart';

/// iPad / wide-layout sidebar (`.side`): brand, primary nav, folder tree,
/// settings + signed-in user at the bottom.
class GlassSideBar extends StatelessWidget {
  final String location;
  const GlassSideBar({super.key, required this.location});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final state = context.watch<AppState>();
    final roots = state.allFolders.where((f) => f.parentId == null || f.parentId!.isEmpty).toList();
    final active = location.startsWith('/profile') ? 'profile' : location.startsWith('/settings') ? 'settings' : 'files';

    return Container(
      width: 250,
      decoration: BoxDecoration(
        color: t.glass,
        border: Border(right: BorderSide(color: t.line)),
      ),
      child: SafeArea(
        bottom: false,
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const AppLogo(size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'NongMa Drive',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: t.ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _Nav(icon: 'list', label: '全部文件', active: active == 'files', onTap: () => context.go('/home')),
              _Nav(
                icon: 'upload',
                label: '传输中心',
                active: false,
                trailing: state.uploads.any((u) => u.status == 'uploading' || u.status == 'queued') ? '${state.uploads.length}' : null,
                onTap: () => context.go('/uploads'),
              ),
              _Nav(icon: 'person', label: '个人资料', active: active == 'profile', onTap: () => context.go('/profile')),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 0, 6),
                child: Text('文件夹', style: TextStyle(fontSize: 13, color: t.muted, fontWeight: FontWeight.w600)),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final f in roots)
                      _Nav(
                        icon: 'chevron',
                        label: f.name,
                        sub: true,
                        active: state.currentFolder == f.id,
                        onTap: () => context.read<AppState>().openFolder(f.id, name: f.name),
                      ),
                    if (roots.isEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(26, 6, 0, 6),
                        child: Text('暂无文件夹', style: TextStyle(fontSize: 13, color: t.dim)),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.only(top: 12),
                decoration: BoxDecoration(border: Border(top: BorderSide(color: t.line))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Nav(icon: 'gear', label: '设置', active: active == 'settings', onTap: () => context.go('/settings')),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text(
                        '已登录 ${state.profile?.name ?? state.profile?.email ?? ''}',
                        style: TextStyle(fontSize: 12, color: t.dim),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Nav extends StatelessWidget {
  final String icon;
  final String label;
  final bool active;
  final bool sub;
  final String? trailing;
  final VoidCallback onTap;
  const _Nav({
    required this.icon,
    required this.label,
    required this.active,
    this.sub = false,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final color = active ? t.accentText : t.muted;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: EdgeInsets.fromLTRB(sub ? 12 : 14, 11, 10, 11),
        decoration: BoxDecoration(
          color: active ? t.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: active ? t.accentBorder : Colors.transparent),
        ),
        child: Row(
          children: [
            SfIcon(icon, size: 15, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontSize: sub ? 14 : 15, color: color, fontWeight: active ? FontWeight.w600 : FontWeight.w500),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (trailing != null)
              Text(trailing!, style: const TextStyle(fontSize: 12, color: AppColors.accent)),
          ],
        ),
      ),
    );
  }
}
