import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nongma_drive/models/models.dart';
import 'package:nongma_drive/providers/app_state.dart';
import 'package:nongma_drive/router.dart';
import 'package:nongma_drive/theme/app_theme.dart';

class LoggedInFakeState extends AppState {
  @override
  bool get ready => true;
  @override
  bool get loggedIn => true;
  @override
  String get baseUrl => 'https://nongma.example.test/';
}

class FilesFakeState extends LoggedInFakeState {
  final List<DriveFile> _files;
  final String _viewMode;
  FilesFakeState(this._files, this._viewMode);

  @override
  List<DriveFile> get files => _files;
  @override
  bool get hasMore => false;
  @override
  int get totalCount => _files.length;
  @override
  String get viewMode => _viewMode;
}

Future<void> _pumpApp(WidgetTester tester, Size size, [AppState? state]) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final s = state ?? LoggedInFakeState();
  await tester.pumpWidget(
    ChangeNotifierProvider<AppState>.value(
      value: s,
      child: MaterialApp.router(
        routerConfig: buildRouter(s),
        theme: AppTheme.dark(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('phone home renders iOS 27 chrome and switches tabs', (tester) async {
    await _pumpApp(tester, const Size(400, 860));
    expect(tester.takeException(), isNull);
    expect(find.text('全部文件'), findsWidgets);
    expect(find.text('这里还没有文件'), findsOneWidget);

    await tester.tap(find.text('传输').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('传输中心'), findsWidgets);
    expect(find.text('还没有上传或下载任务'), findsOneWidget);

    await tester.tap(find.text('我的').last, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('我的'), findsWidgets);
  });

  testWidgets('wide layout renders sidebar and home', (tester) async {
    await _pumpApp(tester, const Size(1400, 900));
    expect(tester.takeException(), isNull);
    expect(find.text('NongMa Drive'), findsWidgets);
    expect(find.text('这里还没有文件'), findsOneWidget);
  });

  for (final view in ['list', 'grid']) {
    testWidgets('home $view scrolls under the glass app bar', (tester) async {
      final files = List.generate(
        24,
        (i) => DriveFile(
          id: '$i',
          name: '汇报材料 $i.pdf',
          key: 'k$i',
          size: 1024 * (i + 1),
          mimeType: 'application/pdf',
          createdAt: '2026-01-0${(i % 9) + 1}T00:00:00Z',
          url: 'https://example.test/f$i',
        ),
      );
      await _pumpApp(tester, const Size(400, 860), FilesFakeState(files, view));
      expect(tester.takeException(), isNull);

      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
