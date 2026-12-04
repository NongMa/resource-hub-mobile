import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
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
  Timer? _debounce;
  bool _searchVisible = false;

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
    super.dispose();
  }

  void _toggleSearch() {
    setState(() => _searchVisible = !_searchVisible);
    if (_searchVisible) {
      // Entering search exits any active multi-select; the two modes are
      // mutually exclusive (the batch bar would cover the search field).
      context.read<AppState>().clearSelection();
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
    final inset = MediaQuery.paddingOf(context).bottom;
    final selecting = state.selected.isNotEmpty;

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _appBar(state, t, wide),
        if (_searchVisible) _searchBar(t),
        _chips(state),
        _sectionTitle(state, t),
        Expanded(child: _content(state, t, wide)),
      ],
    );

    return Scaffold(
      extendBody: true,
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          column,
          if (selecting)
            Positioned(
              left: 14, right: 14, bottom: 92 + inset,
              child: _batchBar(state, t),
            ),
        ],
      ),
      floatingActionButton: !wide
          ? ValueListenableBuilder<bool>(
              valueListenable: keyboardVisible,
              builder: (_, keyboardUp, _) => AnimatedOpacity(
                opacity: selecting || keyboardUp ? 0 : 1,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: IgnorePointer(
                  ignoring: selecting || keyboardUp,
                  child: Padding(
                    // Lift it clear of the floating glass tab bar (60px +
                    // bottom inset + 12px margin) — otherwise the full-screen
                    // tab-bar overlay paints over it.
                    padding: EdgeInsets.only(bottom: 88 + inset),
                    child: _fab(t),
                  ),
                ),
              ),
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }

  Widget _appBar(AppState state, GlassTokens t, bool wide) {
    final inFolder = state.crumbs.isNotEmpty;
    return Padding(
      // iOS 27 large-title navigation bar: generous breathing room above the
      // title, compact glass tool buttons pinned to the trailing edge.
      padding: const EdgeInsets.fromLTRB(18, 10, 14, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (inFolder) ...[
            GlassCircleButton('back', size: 44, onTap: state.openParentFolder),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              inFolder ? state.crumbs.last.name : (wide ? 'NongMa Drive' : '全部文件'),
              style: TextStyle(
                fontSize: wide ? 30 : 28,
                fontWeight: FontWeight.w800,
                color: t.ink,
                height: 1.12,
                letterSpacing: -0.5,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (wide) ...[
            GlassCircleButton('plus', size: 44, onTap: _pickUpload),
            const SizedBox(width: 8),
          ],
          // iOS 27: a single, generous 44pt search hit target in the nav bar.
          GlassCircleButton('search', size: 44, onTap: _toggleSearch),
        ],
      ),
    );
  }

  Widget _searchBar(GlassTokens t) {
    if (!_searchVisible) return const SizedBox.shrink();
    return Padding(
      // Match the folder-chip row's 14px side margins so the field lines up
      // with the rest of the chrome instead of floating wider than it.
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 8),
      child: GlassPanel(
        radius: 12,
        blur: 12,
        shadow: false,
        height: 44,
        padding: const EdgeInsets.fromLTRB(12, 0, 6, 0),
        child: Row(
          children: [
            SfIcon('search', size: 16, color: t.muted),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _search,
                focusNode: _searchFocus,
                textAlignVertical: TextAlignVertical.center,
                style: TextStyle(fontSize: 15, color: t.ink),
                cursorColor: AppColors.accent,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  isDense: true,
                  filled: false,
                  hintText: '搜索文件',
                  hintStyle: TextStyle(fontSize: 15, color: t.muted),
                  contentPadding: EdgeInsets.zero,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  border: InputBorder.none,
                ),
              ),
            ),
            if (_search.text.isNotEmpty)
              InkWell(
                onTap: () {
                  // Cancel the debounce so its `s.query == text` guard won't
                  // swallow the reload after we set the query to empty here.
                  _debounce?.cancel();
                  _search.clear();
                  final s = context.read<AppState>();
                  s.setQuery('');
                  s.loadFiles();
                },
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(
                  width: 44,
                  height: 44,
                  child: Center(child: SfIcon('close', size: 14, color: t.muted)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _chips(AppState state) {
    return SizedBox(
      height: 56,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
        scrollDirection: Axis.horizontal,
        itemCount: state.folders.length + 2,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          if (i == 0) {
            return GlassChip(
              '全部文件',
              icon: 'list',
              active: state.currentFolder.isEmpty,
              onTap: () => state.openFolder(''),
            );
          }
          if (i == state.folders.length + 1) {
            return GlassChip('新建', icon: 'plus', onTap: _createFolder);
          }
          final f = state.folders[i - 1];
          return GlassChip(
            f.name,
            icon: 'folder',
            active: f.id == state.currentFolder,
            onTap: () => state.openFolder(f.id, name: f.name),
          );
        },
      ),
    );
  }

  /// iOS 27 toolbar: a clear, labelled sort button and a two-option
  /// segmented control for the view mode — both with generous hit targets,
  /// instead of cramming tiny icons into the section caption.
  Widget _sectionTitle(AppState state, GlassTokens t) {
    final selecting = state.selected.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 14, 10),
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
          _ViewSegmented(
            mode: state.viewMode,
            onChanged: (m) => state.saveSettings(viewMode: m),
          ),
        ],
      ),
    );
  }

  Widget _sortButton(AppState state, GlassTokens t) {
    return GlassPanel(
      radius: 12,
      height: 34,
      blur: 10,
      shadow: false,
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(horizontal: 11),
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

  Widget _content(AppState state, GlassTokens t, bool wide) {
    final list = state.viewMode == 'grid';
    final w = MediaQuery.sizeOf(context).width;
    final cols = w >= 1200 ? 5 : (w >= 900 ? 4 : (w >= 600 ? 3 : 2));
    final cardH = (w >= 600 ? 164.0 : 148.0);
    // Show the skeleton the moment a folder switch starts: the rows in
    // [_files] still belong to the previous folder until the request lands.
    final switchingFolder = state.filesFolder != state.currentFolder;
    if (switchingFolder || (state.loading && state.files.isEmpty)) {
      return FileListSkeleton(grid: list, columns: cols, cardHeight: cardH);
    }
    if (state.error != null && state.files.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(state.error!, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: t.muted)),
            const SizedBox(height: 12),
            FilledButton(onPressed: state.loadFiles, child: const Text('重试')),
          ],
        ),
      );
    }
    if (state.files.isEmpty) {
      return Center(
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
      );
    }
    final extra = state.hasMore ? 1 : 0;
    return NotificationListener<ScrollNotification>(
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
        child: list
            ? GridView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 110),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisExtent: cardH,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemCount: state.files.length + extra,
                itemBuilder: (_, i) {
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
              )
            : ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 110),
                itemCount: state.files.length + extra,
                itemBuilder: (_, i) {
                  if (i >= state.files.length) return const _LoadingMore();
                  final f = state.files[i];
                  return FileTile(
                    file: f,
                    selected: state.selected.contains(f.id),
                    selectionMode: state.selected.isNotEmpty,
                    onTap: () => state.selected.isNotEmpty ? state.toggleSelected(f.id) : _open(f),
                    onLongPress: () => state.toggleSelected(f.id),
                    onMore: () => _openFileMenu(f),
                  );
                },
              ),
      ),
    );
  }

  Widget _batchBar(AppState state, GlassTokens t) {
    return GlassPanel(
      radius: 22,
      blur: 13,
      strong: true,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: state.selectAll,
              child: Text(
                state.selected.length >= state.files.length && state.files.isNotEmpty
                    ? '已选 ${state.selected.length} 项 · 取消全选'
                    : '已选 ${state.selected.length} 项',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: t.accentText),
              ),
            ),
          ),
          GlassCircleButton('download', onTap: () => _batchDownload(state)),
          const SizedBox(width: 10),
          GlassCircleButton('trash', color: AppColors.red, onTap: () => _batchDelete(state)),
          const SizedBox(width: 10),
          GlassCircleButton('move', onTap: () => _moveSheet(batch: true)),
          const SizedBox(width: 10),
          GlassCircleButton('close', onTap: state.clearSelection),
        ],
      ),
    );
  }

  Widget _fab(GlassTokens t) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _pickUpload,
        borderRadius: BorderRadius.circular(28),
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.accent, AppColors.accentDeep],
            ),
            boxShadow: const [BoxShadow(color: Color(0x805B8CFF), blurRadius: 26, offset: Offset(0, 10))],
          ),
          child: const Center(child: SfIcon('plus', size: 24, color: Colors.white)),
        ),
      ),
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
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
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
    final name = await showDialog<String>(
      context: context,
      useRootNavigator: true,
      builder: (_) => const _NewFolderDialog(),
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

/// 新建文件夹 dialog — wider than the default AlertDialog (20pt side insets
/// instead of 40) and owns its controller so it is disposed after the route
/// is gone.
class _NewFolderDialog extends StatefulWidget {
  const _NewFolderDialog();

  @override
  State<_NewFolderDialog> createState() => _NewFolderDialogState();
}

class _NewFolderDialogState extends State<_NewFolderDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _create() => Navigator.of(context).pop(_ctrl.text.trim());

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: t.bg1,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('新建文件夹', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: t.ink)),
            const SizedBox(height: 14),
            TextField(
              controller: _ctrl,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(hintText: '文件夹名称'),
              onSubmitted: (_) => _create(),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('取消')),
                const SizedBox(width: 8),
                FilledButton(onPressed: _create, child: const Text('创建')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// iOS-style segmented control: two clearly labelled view modes with a
/// 52×28 sliding selection, inside a grouped track.
class _ViewSegmented extends StatelessWidget {
  final String mode;
  final ValueChanged<String> onChanged;
  const _ViewSegmented({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final t = GlassTokens.of(context);
    return Container(
      height: 34,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: t.glass2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segment(t, 'list', 'list', mode == 'list'),
          _segment(t, 'grid', 'grid', mode == 'grid'),
        ],
      ),
    );
  }

  Widget _segment(GlassTokens t, String target, String icon, bool active) {
    return InkWell(
      onTap: active ? null : () => onChanged(target),
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        width: 52,
        height: 28,
        decoration: BoxDecoration(
          color: active ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Center(
          child: SfIcon(icon, size: 15, color: active ? Colors.white : t.muted),
        ),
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
        InkWell(
          onTap: disabled ? null : onTap,
          borderRadius: BorderRadius.circular(12),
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
  Widget build(BuildContext context) =>
      const Padding(padding: EdgeInsets.symmetric(vertical: 18), child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
}
