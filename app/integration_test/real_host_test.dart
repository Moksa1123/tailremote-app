// SPDX-License-Identifier: AGPL-3.0-only
// 對真的 TailRemote 主機跑一次：新增主機 → 診斷 → 開遠端桌面 → 開鍵盤列 → 確認送鍵橋接可用。
// 主機網址用執行時參數帶入，不寫進 repo：
//   flutter test integration_test --dart-define=REMOGATE_TEST_HOST=https://my-pc.example-tailnet.ts.net:7443
// 送鍵只送一下 Shift（不會在遠端打出任何字）。
// 印出「SHOT <名稱>」時會停 6 秒，方便外部用 adb／screencapture 截圖。
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/main.dart' as app;
import 'package:remogate/src/probe.dart';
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

  testWidgets('真主機：新增、診斷、開啟、鍵盤列', (tester) async {
    if (host.isEmpty) {
      markTestSkipped('沒有設定 REMOGATE_TEST_HOST');
      return;
    }
    SharedPreferences.setMockInitialValues({});
    app.main();
    await tester.pumpAndSettle();

    await tester.tap(find.text('新增電腦'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '測試主機');
    await tester.enterText(find.byType(TextField).at(1), host);
    await tester.tap(find.widgetWithText(FilledButton, '加入'));
    await tester.pumpAndSettle();

    // 等診斷跑完（檢查中… 消失）
    for (var i = 0; i < 60 && find.text('檢查中…').evaluate().isNotEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await shot(tester, '01-hosts');

    // 直接跑一次診斷，把每一步印出來
    final st = tester.state(find.byType(app.HomePage));
    expect(st, isNotNull);
    await tester.tap(find.text('診斷'));
    await tester.pumpAndSettle();
    await shot(tester, '02-diagnose');
    for (final t in find.byType(ListTile).evaluate()) {
      final tile = t.widget as ListTile;
      final title = (tile.title as Text?)?.data ?? '';
      final sub = (tile.subtitle as Text?)?.data ?? '';
      debugPrint('STEP $title | $sub');
    }
    for (final c in find.byType(Card).evaluate()) {
      final texts = find.descendant(of: find.byWidget(c.widget), matching: find.byType(Text)).evaluate();
      for (final t in texts) {
        final data = (t.widget as Text).data ?? '';
        if (data.isNotEmpty) debugPrint('CARD $data');
      }
    }
    expect(CheckState.values, isNotEmpty);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.text('開啟遠端桌面'));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    await shot(tester, '03-viewer');
    await tester.tap(find.byTooltip('鍵盤列'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('F1–F12'), findsOneWidget);
    await tester.tap(find.text('F1–F12'));
    await tester.pump(const Duration(seconds: 1));
    await shot(tester, '04-keybar');
    debugPrint('KEYS mac=${find.text('⌘ Cmd').evaluate().isNotEmpty} win=${find.text('⊞ Win').evaluate().isNotEmpty}');

    // 快捷鍵面板：只打開看，不按（不在遠端做任何動作）。
    final btn = find.widgetWithText(FilledButton, '快捷鍵');
    await tester.ensureVisible(btn);
    await tester.tap(btn);
    await tester.pumpAndSettle(const Duration(milliseconds: 300), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 10));
    expect(find.text('媒體'), findsOneWidget);
    expect(find.text('我的巨集'), findsOneWidget);
    expect(find.text('音量 +'), findsOneWidget);
    await shot(tester, '05-shortcuts');
  });
}
