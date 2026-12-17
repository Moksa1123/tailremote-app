// SPDX-License-Identifier: AGPL-3.0-only
// 對真的 TailRemote 主機跑一次：新增電腦 → 診斷 → 連線 → 開鍵盤列 → 確認送鍵橋接可用。
// 電腦網址用執行時參數帶入，不寫進 repo：
//   flutter test integration_test --dart-define=REMOGATE_TEST_HOST=https://my-pc.example-tailnet.ts.net:7443
// 送鍵只送一下 Shift 與四個修飾鍵放開（不會在遠端打出任何字）。
// 印出「SHOT <名稱>」時會停 6 秒，方便外部用 adb／screencapture 截圖。
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/main.dart' as app;
import 'package:remogate/src/remote_input.dart';
import 'package:remogate/src/remote_keys.dart';
import 'package:remogate/src/ui/computer_detail.dart';
import 'package:remogate/src/ui/viewer_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

const host = String.fromEnvironment('REMOGATE_TEST_HOST');

Future<void> shot(WidgetTester tester, String name) async {
  debugPrint('SHOT $name');
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('真主機：新增、診斷、連線、鍵盤列', (tester) async {
    if (host.isEmpty) {
      markTestSkipped('沒有設定 REMOGATE_TEST_HOST');
      return;
    }
    SharedPreferences.setMockInitialValues({});
    app.main();
    await tester.pumpAndSettle();

    await tester.tap(find.text('新增電腦'));
    await tester.pumpAndSettle();
    // 欄位順序：網址 → 名稱（§3.5）
    await tester.enterText(find.byType(TextField).at(0), host);
    await tester.enterText(find.byType(TextField).at(1), '測試電腦');
    await tester.tap(find.widgetWithText(FilledButton, '加入'));
    await tester.pumpAndSettle();
    if (find.widgetWithText(FilledButton, '仍要加入').evaluate().isNotEmpty) {
      await tester.tap(find.widgetWithText(FilledButton, '仍要加入'));
      await tester.pumpAndSettle();
    }

    // 等診斷跑完（「檢查中」消失）
    for (var i = 0; i < 60 && find.textContaining('檢查中').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await shot(tester, '01-computers');

    // 「⋯」›「診斷」，把每一步印出來
    await tester.tap(find.byTooltip('測試電腦 的更多動作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('診斷').last);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 500));
      if (find.byType(StepRow).evaluate().isNotEmpty && find.textContaining('檢查中').evaluate().isEmpty) break;
    }
    await shot(tester, '02-diagnose');
    for (final t in find.descendant(of: find.byType(ComputerDetail), matching: find.byType(Text)).evaluate()) {
      final data = (t.widget as Text).data ?? (t.widget as Text).textSpan?.toPlainText() ?? '';
      if (data.isNotEmpty) debugPrint('STEP $data');
    }

    await tester.tap(find.widgetWithText(FilledButton, '連線'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await shot(tester, '03-viewer');

    // 第三階段：連線畫面外殼。鍵盤列沒開就打開（Mac 視為有實體鍵盤，預設不開）。
    final shell = tester.state<ViewerShellState>(find.byType(ViewerShell));
    if (!shell.showKeys) shell.toggleKeys();
    await tester.pump(const Duration(seconds: 1));
    debugPrint('KEYS mac=${find.text('⌘').evaluate().isNotEmpty} win=${find.text('Win').evaluate().isNotEmpty} '
        'cad=${find.text('Ctrl+Alt+Del').evaluate().isNotEmpty}');
    await shot(tester, '04-keybar');

    // 真的 WebView 走一次 bridge：只送一下 Shift（遠端不會有任何動作），再送四個放開。
    final input = tester.widget<ViewerShell>(find.byType(ViewerShell)).input;
    final sent = await input.keys(strokesFor(const KeyCombo('ShiftLeft')));
    final released = await input.keys(releaseAllMods);
    debugPrint('BRIDGE shift=$sent release=$released');
    expect(sent, isTrue);
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, '04b-after-bridge'); // 看 stage.focus() 有沒有叫出系統鍵盤或捲動畫面

    // 快捷鍵面板：只打開看，不按（不在遠端做任何動作）。
    tester.widget<ViewerShell>(find.byType(ViewerShell)).onShortcuts();
    await tester.pumpAndSettle(const Duration(milliseconds: 300), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10));
    expect(find.byType(SegmentedButton<HostOs>), findsOneWidget);
    await shot(tester, '05-shortcuts');
  });
}
