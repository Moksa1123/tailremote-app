// SPDX-License-Identifier: AGPL-3.0-only
// 焦點框（§2.3）：各種按鈕用鍵盤（Tab）真的取得焦點後，外側相隔 2dp 的框要實際畫出來。
// 讀畫面像素驗證，不只看 widget 屬性（形狀過渡動畫可能把框吃掉）。
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/src/ui/app_theme.dart';

void main() {
  final buttons = <String, Widget>{
    '實心': FilledButton(onPressed: () {}, child: const Text('A')),
    '次要實心': FilledButton.tonal(onPressed: () {}, child: const Text('A')),
    '外框': OutlinedButton(onPressed: () {}, child: const Text('A')),
    '文字': TextButton(onPressed: () {}, child: const Text('A')),
    '圖示': IconButton(onPressed: () {}, icon: const Icon(Icons.settings_rounded)),
  };

  for (final b in Brightness.values) {
    for (final e in buttons.entries) {
      testWidgets('${b.name} ${e.key}按鈕：按 Tab 聚焦後框真的畫出來', (tester) async {
        final theme = buildAppTheme(b);
        final key = GlobalKey();
        await tester.pumpWidget(MaterialApp(
          theme: theme,
          home: RepaintBoundary(key: key, child: Scaffold(body: Center(child: e.value))),
        ));
        final button = find.descendant(of: find.byType(Center), matching: find.byType(Material)).first;

        // 框的中線在按鈕外 2dp 空隙＋1dp（框寬一半）處；取上緣正中間那一點。
        Future<Color> ringPixel() async {
          final rect = tester.getRect(button);
          final p = Offset(rect.center.dx, rect.top - 3);
          late Color c;
          await tester.runAsync(() async {
            final img = await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage();
            final data = (await img.toByteData(format: ui.ImageByteFormat.rawRgba))!;
            final i = (p.dy.round() * img.width + p.dx.round()) * 4;
            c = Color.fromARGB(data.getUint8(i + 3), data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
          });
          return c;
        }

        bool near(Color a, Color b) =>
            (a.r - b.r).abs() < 0.08 && (a.g - b.g).abs() < 0.08 && (a.b - b.b).abs() < 0.08;

        expect(near(await ringPixel(), theme.colorScheme.surface), isTrue, reason: '沒聚焦時不該有框');

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(tester.widget<Material>(button).clipBehavior, Clip.none);
        final px = await ringPixel();
        expect(near(px, theme.colorScheme.primary), isTrue, reason: '聚焦後框的位置應該是 primary，實際是 $px');
      });
    }
  }
}
