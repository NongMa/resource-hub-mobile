import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/models.dart';
import '../../providers/app_state.dart';
import '../../providers/keyboard_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/open_file.dart';
import '../../widgets/file_tile.dart';
import '../../widgets/glass.dart';
import '../../widgets/sf_icon.dart';
import '../../widgets/skeleton.dart';
import '../preview/image_preview_screen.dart';

/// Files home — the mock's "文件列表" / "网格 + 批量操作" screens:
/// floating glass app bar, glass search, folder chips, section title, the
/// list/grid, batch bar and the gradient FAB.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _titleController = GlassLargeTitleController();
  Timer? _debounce;
  bool _searchVisible = false;
  String _lastFolder = '';

  @override
  void initState() {
    super.initState();
    _search.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 350), () {
        final s = context.read<AppState>();
        if (s.query == _search.text.trim()) return;
        s.setQuery(_search.text.trim());
        s.loadFiles();
      });
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _searchFocus.dispose();
    _titleController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() => _searchVisible = !_searchVisible);
    if (_searchVisible) {
      // Entering search exits any active multi-select; the two modes are
      // mutually exclusive (the batch bar would cover the search field).
      context.read<AppState>().clearSelection();
      final c = _titleController.scrollController;
      if (c.hasClients) c.jumpTo(0);
      _searchFocus.requestFocus();
    } else {
      _search.clear();
      final s = context.read<AppState>();
      s.setQuery('');
      s.loadFiles();
    }
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final t = GlassTokens.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pad = MediaQuery.paddingOf(context);
    final selecting = state.selected.isNotEmpty;
    final inFolder = state.crumbs.isNotEmpty;
    final title = inFolder ? state.crumbs.last.name : (wide ? 'NongMa Drive' : '全部文件');

    // A folder switch starts a fresh scroll (and collapses state) at the top.
    if (_lastFolder != state.currentFolder) {
      _lastFolder = state.currentFolder;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final c = _titleController.scrollController;
        if (c.hasClients) c.jumpTo(0);
      });
    }

    return Stack(
      children: [
        Positioned.fill(
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.pixels >= n.metrics.maxScrollExtent - 320) state.loadMore();
              return false;
            },
            child: RefreshIndicator(
              onRefresh: state.loadFiles,
              color: AppColors.accent,
              backgroundColor: Colors.transparent,
              // No elevation: the raised circle's shadow was reading as a blurry
              // halo behind the spinner.
              elevation: 0,
              strokeWidth: 2.5,
              displacement: 48,
              child: CustomScrollView(
                controller: _titleController.scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: pad.top + 44)),
                  GlassLargeTitle(
                    text: title,
                    controller: _titleController,
                    color: t.ink,
                    padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
                    searchBarPadding: EdgeInsets.fromLTRB(18 + pad.left, 2, 18 + pad.right, 10),
                    searchBar: _searchVisible ? _searchBar(t) : null,
                  ),
                  SliverToBoxAdapter(child: _chips(state)),
                  SliverToBoxAdapter(child: _sectionTitle(state, t)),
                  ..._contentSlivers(state, t, pad),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: _appBar(t, wide, title, inFolder, state),
        ),
        if (selecting)
          Positioned(
            left: 14, right: 14, bottom: 92 + pad.bottom,
            child: _batchBar(state, t),
          ),
        if (!wide)
          Positioned(
            right: 16,
            // Lift it clear of the floating glass tab bar (60px + bottom
            // inset + margin) — otherwise the tab bar paints over it.
            bottom: 104 + pad.bottom,
            child: ValueListenableBuilder<bool>(
              valueListenable: keyboardVisible,
              builder: (_, keyboardUp, _) => AnimatedOpacity(
                opacity: selecting || keyboardUp ? 0 : 1,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: IgnorePointer(
                  ignoring: selecting || keyboardUp,
                  child: _fab(t),
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// iOS 27 navigation bar: a scroll-under blurred surface with a hairline,
  /// a centered inline title that fades in as the large title collapses, and
  /// 40pt glass tool buttons (2pt clear of the 44pt bar's top/bottom edges).
  /// Standalone inside the shell's body, so it is wrapped in its own premium
  /// isolation scope like a scaffold app bar.
  Widget _appBar(GlassTokens t, bool wide, String title, bool inFolder, AppState state) {
    return GlassIsolationScope(
      isolated: true,
      defaultQuality: GlassQuality.premium,
      child: GlassAppBar(
        title: Text(
          title,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: t.ink),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        leading: inFolder
            ? GlassCircleButton('back', size: 40, onTap: state.openParentFolder)
            : null,
        actions: [
          if (wide) GlassCircleButton('plus', size: 40, onTap: _pickUpload),
          GlassCircleButton('search', size: 40, onTap: _toggleSearch),
        ],
        padding: const EdgeInsets.symmetric(horizontal: 10),
        largeTitleController: _titleController,
      ),
    );
  }

  Widget _searchBar(GlassTokens t) {
    return GlassSearchBar(
      controller: _search,
      focusNode: _searchFocus,
      placeholder: '搜索文件',
      height: 44,
      textStyle: TextStyle(fontSize: 15, color: t.ink),
      placeholderStyle: TextStyle(fontSize: 15, color: t.muted),
      searchIconColor: t.muted,
      clearIconColor: t.muted,
      cursorColor: AppColors.accent,
      onChanged: (_) {
        // Cancel the debounce so its `s.query == text` guard won't swallow
        // the reload after clearing the query to empty.
        if (_search.text.isEmpty) {
          _debounce?.cancel();
          final s = context.read<AppState>();
          s.setQuery('');
          s.loadFiles();
        }
      },
    );
  }

  Widget _chips(AppState state) {
    final h = MediaQuery.paddingOf(context);
    return SizedBox(
      height: 56,
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(18 + h.left, 4, 18 + h.right, 10),
        scrollDirection: Axis.horizontal,
        itemCount: state.folders.length + 2,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          if (i == 0) {
            return _folderChip(
              label: '全部文件',
              icon: 'list',
              active: state.currentFolder.isEmpty,
              onTap: () => state.openFolder(''),
            );
          }
          if (i == state.folders.length + 1) {
            return _folderChip(
              label: '新建',
              icon: 'plus',
              active: false,
              onTap: _createFolder,
            );
          }
          final f = state.folders[i - 1];
          return _folderChip(
            label: f.name,
            icon: 'folder',
            active: f.id == state.currentFolder,
            onTap: () => state.openFolder(f.id, name: f.name),
          );
        },
      ),
    );
  }

  Widget _folderChip({
    required String label,
    required String icon,
    required bool active,
    required VoidCallback onTap,
  }) {
    final t = GlassTokens.of(context);
    return GlassToggle.button(
      value: active,
      onChanged: (_) => onTap(),
      label: label,
      icon: SfIcon(icon, size: 16),
      iconSize: 16,
      spacing: 5,
      minHeight: 36,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      activeColor: AppColors.accent,
      foregroundColor: t.ink,
      activeForegroundColor: Colors.white,
      labelStyle: TextStyle(
        fontSize: 14,
        fontWeight: active ? FontWeight.w700 : FontWeight.w500,
      ),
    );
  }

  /// iOS 27 toolbar: a clear, labelled sort button and a two-option
  /// segmented control for the view mode — both with generous hit targets,
  /// instead of cramming tiny icons into the section caption.
  Widget _sectionTitle(AppState state, GlassTokens t) {
    final selecting = state.selected.isNotEmpty;
    final h = MediaQuery.paddingOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(18 + h.left, 8, 14 + h.right, 10),
      child: Row(
        children: [
          Text(
            '文件 · ${state.totalCount}',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: t.muted, letterSpacing: 0.4),
          ),
          if (selecting) ...[
            const SizedBox(width: 8),
            Text('已选 ${state.selected.length} 项', style: const TextStyle(fontSize: 13, color: AppColors.accent)),
          ],
          const Spacer(),
          _sortButton(state, t),
          const SizedBox(width: 8),
          SizedBox(
            width: 112,
            height: 34,
            child: GlassSegmentedControl(
              segments: [
                GlassSegment(icon: SfIcon('list', size: 15), tooltip: '列表视图'),
                GlassSegment(icon: SfIcon('grid', size: 15), tooltip: '网格视图'),
              ],
              selectedIndex: state.viewMode == 'grid' ? 1 : 0,
              onSegmentSelected: (i) =>
                  state.saveSettings(viewMode: i == 0 ? 'list' : 'grid'),
              height: 34,
              borderRadius: 12,
              indicatorBorderRadius: 9,
              padding: const EdgeInsets.all(2),
              indicatorExpansion: EdgeInsets.zero,
              indicatorColor: AppColors.accent,
              backgroundColor: t.glass2,
              selectedIconColor: Colors.white,
              unselectedIconColor: t.muted,
              iconSize: 15,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sortButton(AppState state, GlassTokens t) {
    return GlassButton.custom(
      onTap: () async {
        final v = await showGlassOptions<bool>(
          context,
          title: '排序方式',
          selected: state.ascending,
          options: const [
            GlassOption(false, '最新在前'),
            GlassOption(true, '最早在前'),
          ],
        );
        if (v != null) state.setAscending(v);
      },
      width: 100,
      height: 34,
      shape: const LiquidRoundedSuperellipse(borderRadius: 12),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            state.ascending ? '最早在前' : '最新在前',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: t.ink),
          ),
          const SizedBox(width: 5),
          SfIcon('sort', size: 14, color: AppColors.accent),
        ],
      ),
    );
  }

  List<Widget> _contentSlivers(AppState state, GlassTokens t, EdgeInsets pad) {
    final list = state.viewMode == 'grid';
    final w = MediaQuery.sizeOf(context).width;
    final cols = w >= 1200 ? 5 : (w >= 900 ? 4 : (w >= 600 ? 3 : 2));
    // Thumbnail + 8 gap + name + size caption.
    final cardH = (w >= 600 ? 168.0 : 152.0);
    // Show the skeleton the moment a folder switch starts: the rows in
    // [_files] still belong to the previous folder until the request lands.
    final switchingFolder = state.filesFolder != state.currentFolder;
    if (switchingFolder || (state.loading && state.files.isEmpty)) {
      return [
        SliverToBoxAdapter(
          child: FileListSkeleton(grid: list, columns: cols, cardHeight: cardH),
        ),
      ];
    }
    if (state.error != null && state.files.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 80),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(state.error!, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: t.muted)),
                  const SizedBox(height: 12),
                  GlassButton.custom(
                    onTap: state.loadFiles,
                    width: 96,
                    height: 40,
                    shape: const LiquidRoundedSuperellipse(borderRadius: 12),
                    surfaceStyle: GlassSurfaceStyle.solid,
                    color: AppColors.accent,
                    child: const Text(
                      '重试',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }
    if (state.files.isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 80),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SfIcon(state.query.isEmpty ? 'folder' : 'search', size: 40, color: t.dim),
                  const SizedBox(height: 10),
                  Text(state.query.isEmpty ? '这里还没有文件' : '没有找到匹配的文件', style: TextStyle(fontSize: 15, color: t.ink)),
                  const SizedBox(height: 4),
                  Text(
                    state.query.isEmpty ? '上传文件或新建文件夹开始使用' : '换个关键词试试',
                    style: TextStyle(fontSize: 13, color: t.dim),
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }
    final extra = state.hasMore ? 1 : 0;
    final edge = EdgeInsets.fromLTRB(14 + pad.left, 0, 14 + pad.right, 110 + pad.bottom);
    if (list) {
      return [
        SliverPadding(
          padding: edge,
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisExtent: cardH,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, i) {
                if (i >= state.files.length) return const _LoadingMore();
                final f = state.files[i];
                return FileCard(
                  file: f,
                  selected: state.selected.contains(f.id),
                  selectionMode: state.selected.isNotEmpty,
                  onTap: () => state.selected.isNotEmpty ? state.toggleSelected(f.id) : _open(f),
                  onLongPress: () => state.toggleSelected(f.id),
                  onMore: () => _openFileMenu(f),
                );
              },
              childCount: state.files.length + extra,
            ),
          ),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: edge,
        // One inset-grouped surface behind the whole list — iOS 27
        // grouped-table look, no per-row borders or shadows.
        sliver: DecoratedSliver(
          decoration: BoxDecoration(
            color: t.group,
            borderRadius: BorderRadius.circular(22),
          ),
          sliver: SliverList.builder(
            itemCount: state.files.length + extra,
            itemBuilder: (_, i) {
              if (i >= state.files.length) return const _LoadingMore();
              final f = state.files[i];
              final n = state.files.length;
              return FileTile(
                file: f,
                selected: state.selected.contains(f.id),
                selectionMode: state.selected.isNotEmpty,
                onTap: () => state.selected.isNotEmpty ? state.toggleSelected(f.id) : _open(f),
                onLongPress: () => state.toggleSelected(f.id),
                onMore: () => _openFileMenu(f),
                first: i == 0,
                last: i == n - 1 && !state.hasMore,
                separator: i < n - 1,
              );
            },
          ),
        ),
      ),
    ];
  }

  Widget _batchBar(AppState state, GlassTokens t) {
    return GlassContainer(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      shape: const LiquidRoundedSuperellipse(borderRadius: 22),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: state.selectAll,
              child: Text(
                state.selected.length >= state.files.length && state.files.isNotEmpty
                    ? '已选 ${state.selected.length} 项 · 取消全选'
                    : '已选 ${state.selected.length} 项',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: t.accentText),
              ),
            ),
          ),
          // Plain icon actions on top of the glass platter — no nested glass.
          GlassIconAction('download', size: 20, onTap: () => _batchDownload(state)),
          const SizedBox(width: 4),
          GlassIconAction('trash', size: 20, color: AppColors.red, onTap: () => _batchDelete(state)),
          const SizedBox(width: 4),
          GlassIconAction('move', size: 20, onTap: () => _moveSheet(batch: true)),
          const SizedBox(width: 4),
          GlassIconAction('close', size: 20, onTap: state.clearSelection),
        ],
      ),
    );
  }

  Widget _fab(GlassTokens t) {
    return GlassButton.custom(
      onTap: _pickUpload,
      width: 56,
      height: 56,
      shape: const LiquidOval(),
      style: GlassButtonStyle.prominent,
      tintColor: AppColors.accent,
      child: const SfIcon('plus', size: 24, color: Colors.white),
    );
  }

  // -------------------------------------------------------------- actions

  Future<void> _open(DriveFile f) async {
    if (f.isImage) {
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(builder: (_) => ImagePreviewScreen(file: f), fullscreenDialog: true),
      );
      return;
    }
    await openFileWithSystem(context, f);
  }

  void _openFileMenu(DriveFile f) {
    final t = GlassTokens.of(context);
    showGlassSheet<void>(
      context,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: t.ink)),
          ),
          const SizedBox(height: 8),
          Container(height: 0.5, color: t.line.withValues(alpha: .35)),
          const SizedBox(height: 4),
          _SheetRow(icon: 'download', label: '下载', onTap: () { Navigator.of(context, rootNavigator: true).pop(); _batchDownload(context.read<AppState>(), files: [f]); }),
          _SheetRow(icon: 'share', label: '分享', onTap: () { Navigator.of(context, rootNavigator: true).pop(); _share(f); }),
          _SheetRow(icon: 'link', label: '复制链接', onTap: () { Navigator.of(context, rootNavigator: true).pop(); _copyLink(f); }),
          if (f.isImage)
            _SheetRow(icon: 'photo', label: '保存到相册', onTap: () { Navigator.of(context, rootNavigator: true).pop(); _saveToAlbum(f); }),
          _SheetRow(icon: 'move', label: '移动到…', onTap: () { Navigator.of(context, rootNavigator: true).pop(); _moveSheet(batch: false, file: f); }),
          _SheetRow(icon: 'trash', label: '删除', color: AppColors.red, isLast: true, onTap: () { Navigator.of(context, rootNavigator: true).pop(); _delete(f); }),
        ],
      ),
    );
  }

  Future<void> _share(DriveFile f) async {
    try {
      final url = await context.read<AppState>().api.share(f.id);
      if (!mounted) return;
      if (url.isEmpty) {
        toast(context, '分享失败');
        return;
      }
      await SharePlus.instance.share(ShareParams(text: url, title: f.name));
    } catch (e) {
      if (!mounted) return;
      toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _copyLink(DriveFile f) async {
    try {
      final url = await context.read<AppState>().api.share(f.id);
      if (!mounted) return;
      if (url.isEmpty) {
        toast(context, '获取链接失败');
        return;
      }
      await Clipboard.setData(ClipboardData(text: url));
      if (mounted) toast(context, '链接已复制');
    } catch (e) {
      if (!mounted) return;
      toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _saveToAlbum(DriveFile f) async {
    toast(context, '正在保存到相册…');
    try {
      await context.read<AppState>().transfers.saveImageToAlbum(f);
      if (mounted) toast(context, '已保存到相册');
    } catch (e) {
      if (!mounted) return;
      toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _delete(DriveFile f) async {
    final ok = await confirmDialog(context, title: '删除文件', message: '确定删除「${f.name}」？此操作不可恢复。', confirmLabel: '删除', danger: true);
    if (!ok || !mounted) return;
    final state = context.read<AppState>();
    try {
      await state.api.deleteFile(f.id);
      await state.loadFiles();
      if (mounted) toast(context, '已删除');
    } catch (e) {
      if (mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _batchDelete(AppState state) async {
    final n = state.selected.length;
    final ok = await confirmDialog(context, title: '删除 $n 个文件', message: '确定删除所选的 $n 个文件？此操作不可恢复。', confirmLabel: '删除', danger: true);
    if (!ok || !mounted) return;
    await state.deleteSelected();
    if (mounted) toast(context, '已删除 $n 个文件');
  }

  Future<void> _batchDownload(AppState state, {List<DriveFile>? files}) async {
    final list = files ?? state.selectedFiles;
    if (list.isEmpty) return;
    final block = await context.read<AppState>().transfers.downloadBlock();
    if (!mounted) return;
    if (block != null) {
      toast(context, block);
      return;
    }
    final n = state.transfers.enqueueDownloads(list);
    if (!mounted) return;
    toast(context, '已加入 $n 个下载任务');
    if (files == null) state.clearSelection();
  }

  /// Depth of every folder (for the indented "移动到" list).
  Map<String, int> _depths(AppState state) {
    final byId = {for (final f in state.allFolders) f.id: f};
    int depthOf(DriveFolder f) {
      var d = 0;
      var p = f.parentId;
      while (p != null && p.isNotEmpty && byId.containsKey(p) && d < 24) {
        d++;
        p = byId[p]!.parentId;
      }
      return d;
    }

    return {for (final f in state.allFolders) f.id: depthOf(f)};
  }

  Future<void> _moveSheet({required bool batch, DriveFile? file}) async {
    final state = context.read<AppState>();
    final depths = _depths(state);
    final current = state.currentFolder;
    String? target;
    await showGlassSheet<String>(
      context,
      solid: true,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('移动到', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                children: [
                  _SheetRow(
                    icon: 'list',
                    label: '根目录',
                    disabled: current.isEmpty,
                    onTap: () => Navigator.of(context, rootNavigator: true).pop(''),
                  ),
                  for (final d in state.allFolders)
                    Padding(
                      padding: EdgeInsets.only(left: (depths[d.id] ?? 0) * 14.0),
                      child: _SheetRow(
                        icon: 'folder',
                        label: d.name,
                        disabled: d.id == current,
                        onTap: () => Navigator.of(context, rootNavigator: true).pop(d.id),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ).then((v) => target = v);
    if (target == null || !mounted) return;
    try {
      if (batch) {
        await state.moveSelected(target!);
      } else {
        await state.api.moveFile(file!.id, target!);
        await state.loadFiles();
      }
      if (mounted) toast(context, '已移动到「${target!.isEmpty ? '根目录' : state.allFolders.firstWhere((d) => d.id == target, orElse: () => DriveFolder(id: '', name: '根目录', createdAt: '')).name}」');
    } catch (e) {
      if (mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _createFolder() async {
    final name = await showGlassSheet<String>(
      context,
      solid: true,
      child: const _NewFolderSheet(),
    );
    if (name == null || name.isEmpty || !mounted) return;
    final state = context.read<AppState>();
    try {
      await state.api.createFolder(name, parent: state.currentFolder);
      await Future.wait([state.loadFolders(), state.loadAllFolders()]);
      if (mounted) toast(context, '已创建「$name」');
    } catch (e) {
      if (mounted) toast(context, e.toString().replaceAll('Exception: ', ''));
    }
  }

  Future<void> _pickUpload() async {
    final r = await FilePicker.platform.pickFiles(allowMultiple: true);
    if (r == null || r.files.isEmpty) return;
    final paths = r.files.where((f) => f.path != null).map((f) => f.path!).toList();
    if (paths.isEmpty || !mounted) return;
    final st = context.read<AppState>();
    final n = await st.transfers.enqueueUploads(paths, folderId: st.currentFolder);
    if (!mounted) return;
    toast(context, '已加入 $n 个上传任务');
    context.go('/uploads');
  }
}

/// 新建文件夹 sheet — owns its controller so it is disposed after the route
/// is gone.
class _NewFolderSheet extends StatefulWidget {
  const _NewFolderSheet();

  @override
  State<_NewFolderSheet> createState() => _NewFolderSheetState();
}

class _NewFolderSheetState extends State<_NewFolderSheet> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _create() => Navigator.of(context, rootNavigator: true).pop(_ctrl.text.trim());

  void _cancel() => Navigator.of(context, rootNavigator: true).pop();

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('新建文件夹', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: t.ink)),
          const SizedBox(height: 14),
          GlassTextField(
            controller: _ctrl,
            placeholder: '文件夹名称',
            autofocus: true,
            textInputAction: TextInputAction.done,
            textStyle: TextStyle(fontSize: 15, color: t.ink),
            placeholderStyle: TextStyle(fontSize: 15, color: t.dim),
            onSubmitted: (_) => _create(),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              GlassButton.custom(
                onTap: _cancel,
                width: 76,
                height: 40,
                shape: const LiquidRoundedSuperellipse(borderRadius: 12),
                surfaceStyle: GlassSurfaceStyle.solid,
                child: Text('取消', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: t.ink)),
              ),
              const SizedBox(width: 8),
              GlassButton.custom(
                onTap: _create,
                width: 88,
                height: 40,
                shape: const LiquidRoundedSuperellipse(borderRadius: 12),
                surfaceStyle: GlassSurfaceStyle.solid,
                color: AppColors.accent,
                child: const Text(
                  '创建',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SheetRow extends StatelessWidget {
  final String icon;
  final String label;
  final Color? color;
  final bool disabled;
  final bool isLast;
  final VoidCallback onTap;
  const _SheetRow({
    required this.icon,
    required this.label,
    this.color,
    this.disabled = false,
    this.isLast = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    final c = disabled ? t.dim : (color ?? t.ink);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: disabled ? null : onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Fixed icon column keeps every glyph on the same optical axis.
                SizedBox(width: 22, child: Center(child: SfIcon(icon, size: 19, color: c))),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(fontSize: 15, color: c, height: 1.25),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (disabled) Text('当前', style: TextStyle(fontSize: 12, color: t.dim)),
              ],
            ),
          ),
        ),
        // Hairline separator — iOS action-sheet grouping, drawn translucent.
        if (!isLast) Container(height: 0.5, color: t.line.withValues(alpha: .35)),
      ],
    );
  }
}

class _LoadingMore extends StatelessWidget {
  const _LoadingMore();
  @override
  Widget build(BuildContext context) => const Padding(
      padding: EdgeInsets.symmetric(vertical: 18),
      child: Center(child: GlassProgressIndicator.circular(size: 20, strokeWidth: 2, color: AppColors.accent)),
    );
}
