import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/glass.dart';

/// Downloads [f] (if needed) and hands it to the system "open with" chooser.
/// The progress dialog is dismissible and cancels the download, so a slow or
/// stalled transfer can never trap the user.
Future<void> openFileWithSystem(BuildContext context, DriveFile f) async {
  final state = context.read<AppState>();
  final block = await state.transfers.downloadBlock();
  if (!context.mounted) return;
  if (block != null) {
    toast(context, block);
    return;
  }

  final progress = ValueNotifier<double?>(0);
  final token = CancelToken();
  var finished = false;

  final dialog = GlassDialog.show<void>(
    context: context,
    barrierDismissible: true,
    title: '正在打开',
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 12),
        ValueListenableBuilder<double?>(
          valueListenable: progress,
          builder: (_, v, _) => GlassProgressIndicator.linear(
            value: v,
            height: 4,
            minWidth: 0,
            color: AppColors.accent,
          ),
        ),
      ],
    ),
    actions: [
      GlassDialogAction(
        label: '取消',
        isCancel: true,
        onPressed: () => Navigator.of(context, rootNavigator: true).pop(),
      ),
    ],
  );
  dialog.then((_) {
    if (finished) return;
    finished = true;
    token.cancel('用户取消');
  });

  try {
    final path = await state.transfers.openWithSystem(
      f,
      onProgress: (p) => progress.value = p / 100,
      cancelToken: token,
    );
    if (!context.mounted || finished) return;
    finished = true;
    Navigator.of(context, rootNavigator: true).pop();
    final r = await OpenFilex.open(path!);
    if (!context.mounted) return;
    if (r.type != ResultType.done) toast(context, '没有可打开此文件的应用');
  } on DioException catch (e) {
    if (CancelToken.isCancel(e) || !context.mounted) return;
    if (!finished) {
      finished = true;
      Navigator.of(context, rootNavigator: true).pop();
    }
    toast(context, e.toString().replaceAll('Exception: ', ''));
  } catch (e) {
    if (!context.mounted) return;
    if (!finished) {
      finished = true;
      Navigator.of(context, rootNavigator: true).pop();
    }
    toast(context, e.toString().replaceAll('Exception: ', ''));
  }
}