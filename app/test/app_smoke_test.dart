// SPDX-License-Identifier: AGPL-3.0-only
// 整個 App 開得起來：語言、主題、本地化 delegate 設定錯誤會在這裡被抓到。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App 以台灣正體中文開啟且沒有錯誤', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const RemoGateApp());
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    final ctx = tester.element(find.byType(Scaffold).first);
    expect(Localizations.localeOf(ctx).toLanguageTag(), 'zh-Hant-TW');
    expect(MaterialLocalizations.of(ctx).okButtonLabel, isNot('OK'));
  });
}
