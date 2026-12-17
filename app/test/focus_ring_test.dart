// SPDX-License-Identifier: AGPL-3.0-only
// 焦點框（§2.3）：各種按鈕用鍵盤聚焦時，都要畫出外側焦點框。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/src/ui/app_theme.dart';

void main() {
  final buttons = <String, Widget Function(FocusNode)>{
    '實心': (n) => FilledButton(focusNode: n, onPressed: () {}, child: const Text('A')),
    '次要實心': (n) => FilledButton.tonal(focusNode: n, onPressed: () {}, child: const Text('A')),
    '外框': (n) => OutlinedButton(focusNode: n, onPressed: () {}, child: const Text('A')),
    '文字': (n) => TextButton(focusNode: n, onPressed: () {}, child: const Text('A')),
    '圖示': (n) => IconButton(focusNode: n, onPressed: () {}, icon: const Icon(Icons.settings_rounded)),
  };

  for (final e in buttons.entries) {
    testWidgets('${e.key}按鈕聚焦時有焦點框，沒聚焦時沒有', (tester) async {
      FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(MaterialApp(theme: buildAppTheme(Brightness.light), home: Scaffold(body: Center(child: e.value(node)))));
      // 按鈕的 Material 不裁切（框畫在外面才不會被切掉），聚焦時形狀換成會畫框的 RingedStadiumBorder。
      Material material() =>
          tester.widget<Material>(find.descendant(of: find.byType(Center), matching: find.byType(Material)).first);
      expect(material().shape, isNot(isA<RingedStadiumBorder>()));
      node.requestFocus();
      await tester.pumpAndSettle();
      expect(material().shape, isA<RingedStadiumBorder>());
      expect(material().clipBehavior, Clip.none);
    });
  }
}
