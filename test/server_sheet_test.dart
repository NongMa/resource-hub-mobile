import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

import 'package:nongma_drive/providers/app_state.dart';
import 'package:nongma_drive/router.dart';
import 'package:nongma_drive/theme/app_theme.dart';

class FakeState extends AppState {
  String fakeBase = 'https://nongma.bbroot.com/';

  @override
  bool get ready => true;
  @override
  bool get loggedIn => false;
  @override
  String get baseUrl => fakeBase;
  @override
  bool get serverConfigured => fakeBase.trim().isNotEmpty;
  @override
  Future<void> saveSettings({
    String? baseUrl,
    int? maxDownloads,
    int? maxUploads,
    String? viewMode,
    String? themeMode,
    bool? quickUpload,
    bool? wifiOnly,
  }) async {
    if (baseUrl != null) {
      fakeBase = baseUrl.trim();
      notifyListeners();
    }
  }
}

void main() {
  testWidgets('server sheet save, clear and dismiss are all safe',
      (tester) async {
    final state = FakeState();
    final router = buildRouter(state);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp.router(routerConfig: router, theme: AppTheme.dark()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('登录'), findsWidgets);

    // Save an address — the sheet pops and its controller is disposed.
    await tester.tap(find.textContaining('服务器设置'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(GlassTextField).last, 'https://example.test/');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // Let the "服务器地址已更新" toast expire so it doesn't sit over the
    // sheet's save button when the sheet is reopened.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    // Clear the address — saving empty is allowed and flips the UI to
    // "unconfigured"; the login button gets disabled.
    await tester.tap(find.textContaining('服务器设置'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(GlassTextField).last, '');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(state.serverConfigured, isFalse);
    expect(find.textContaining('未配置服务器'), findsOneWidget);

    // Re-open and dismiss via the barrier — dispose path again.
    await tester.tap(find.textContaining('未配置服务器'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(20, 80));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    // ignore: avoid_print
    print('server sheet ok');
  });
}