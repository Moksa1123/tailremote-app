// SPDX-License-Identifier: AGPL-3.0-only
// iPhone 模擬器冒煙測試（對假的檢視器頁）：連線 → 送鍵 → 一鍵解鎖的密碼保管（鑰匙圈＋Face ID）→ 逐鍵送密碼。
// 假主機網址用執行時參數帶入，不寫進 repo：
//   flutter test integration_test/ios_smoke_test.dart -d <模擬器> --dart-define=REMOGATE_TEST_HOST=http://192.168.x.x:7444
// Face ID：測試前在模擬器登記（Features › Face ID › Enrolled），測試中外部持續送「符合」通知。
// 結果用 debugPrint 印「SMOKE …」，假主機那邊記錄實際收到的按鍵。
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:remogate/main.dart' as app;
import 'package:remogate/src/remote_input.dart';
import 'package:remogate/src/unlock.dart';
import 'package:remogate/src/ui/viewer_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

const host = String.fromEnvironment('REMOGATE_TEST_HOST');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('iPhone：連線、送鍵、鑰匙圈保管、逐鍵送密碼', (tester) async {
    if (host.isEmpty) {
      markTestSkipped('沒有設定 REMOGATE_TEST_HOST');
      return;
    }
    final u = Uri.parse(host);
    SharedPreferences.setMockInitialValues({
      'remogate.hosts.v1': jsonEncode([
        {'name': 'smoke', 'host': u.host, 'port': u.port, 'mode': 'direct'},
      ]),
    });
    app.main();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }

    await tester.tap(find.textContaining('smoke').first);
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    final shell = tester.state<ViewerShellState>(find.byType(ViewerShell));
    debugPrint('SMOKE viewer open');

    await shell.sendCombo(const KeyCombo('KeyQ'));
    await tester.pump(const Duration(seconds: 1));
    debugPrint('SMOKE sent KeyQ');

    final store = NativeSecretStore(title: 'Moksa Remote 測試', subtitle: '', cancel: '取消');
    try {
      await store.write('smoke-host', 'aB!x9');
      debugPrint('SMOKE vault write ok');
      final pw = await store.read('smoke-host');
      debugPrint('SMOKE vault read ${pw == 'aB!x9' ? 'match' : 'MISMATCH'}');
      await store.delete('smoke-host');
      try {
        await store.read('smoke-host');
        debugPrint('SMOKE vault after delete: returned');
      } catch (e) {
        debugPrint('SMOKE vault after delete: $e');
      }
    } catch (e) {
      debugPrint('SMOKE vault error: $e');
    }

    final ok = await shell.typePassword('aB!x9', stillValid: () async => true);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    debugPrint('SMOKE typePassword $ok');
  });
}
