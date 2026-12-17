// SPDX-License-Identifier: AGPL-3.0-only
// 規格樣張：把主題、狀態表示法、按鈕與焦點框畫成圖，供評審看。
// 只有設定環境變數 REMOGATE_SPECIMEN_DIR 時才輸出（圖不放進 git）。
// 樣張字寬跟真機系統字不同，只當版面參考（§6）。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/src/ui/app_theme.dart';
import 'package:remogate/src/ui/tokens.dart';

class _Status {
  const _Status(this.label, this.icon, this.kind);
  final String label;
  final IconData? icon;
  final String kind; // success / warning / error / none
}

const _statuses = [
  _Status('可以連線・32 毫秒', Icons.check_circle_rounded, 'success'),
  _Status('可以連線（備用路線）', Icons.shield_rounded, 'warning'),
  _Status('連不上・點看原因', Icons.link_off_rounded, 'error'),
  _Status('檢查中', null, 'none'),
  _Status('還沒檢查', Icons.radio_button_unchecked_rounded, 'none'),
];

class _Specimen extends StatelessWidget {
  const _Specimen();

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final s = StatusColors.of(context);
    final bp = Breakpoint.of(context);
    Color tone(String k) => switch (k) {
          'success' => s.success.color,
          'warning' => s.warning.color,
          'error' => c.error,
          _ => c.onSurfaceVariant,
        };
    return Scaffold(
      appBar: AppBar(title: const Text('我的電腦'), actions: [
        IconButton(onPressed: () {}, tooltip: '求助', icon: const Icon(Icons.help_outline_rounded)),
        IconButton(onPressed: () {}, tooltip: '設定', icon: const Icon(Icons.settings_rounded)),
      ]),
      body: ListView(padding: EdgeInsets.symmetric(horizontal: bp.pageMargin, vertical: Space.s), children: [
        Text('寬 ${MediaQuery.sizeOf(context).width.round()}・${bp.name}・字級 ${MediaQuery.textScalerOf(context).scale(1)}x',
            style: t.bodySmall),
        const SizedBox(height: Space.s),
        for (final st in _statuses)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: Card(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: Sizes.listRowMin),
                child: ListTile(
                  leading: const Icon(Icons.laptop_rounded),
                  title: const Text('工作室 MacBook'),
                  subtitle: Row(children: [
                    st.icon == null
                        ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(st.icon, size: 18, color: tone(st.kind)),
                    const SizedBox(width: Space.xs),
                    Flexible(child: Text(st.label, style: t.bodyMedium?.copyWith(color: tone(st.kind)))),
                  ]),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            ),
          ),
        const SizedBox(height: Space.l),
        Wrap(spacing: Space.s, runSpacing: Space.s, children: [
          FilledButton(onPressed: () {}, child: const Text('連線')),
          OutlinedButton(onPressed: () {}, child: const Text('診斷')),
          TextButton(onPressed: () {}, child: const Text('重試')),
        ]),
        const SizedBox(height: Space.l),
        Text('焦點框（鍵盤操作時）', style: t.titleSmall),
        const SizedBox(height: Space.s),
        Wrap(spacing: Space.l, runSpacing: Space.l, children: [
          FilledButton(statesController: _focused(), onPressed: () {}, child: const Text('連線')),
          OutlinedButton(statesController: _focused(), onPressed: () {}, child: const Text('診斷')),
          IconButton(statesController: _focused(), onPressed: () {}, icon: const Icon(Icons.settings_rounded)),
          FocusRing(
            focused: true,
            child: Container(
              width: 120,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: c.surfaceContainerHigh, borderRadius: BorderRadius.circular(Radii.list)),
              child: const Text('清單列'),
            ),
          ),
        ]),
        const SizedBox(height: Space.l),
        Wrap(spacing: Space.s, runSpacing: Space.s, children: [
          for (final e in {'success': s.success, 'warning': s.warning}.entries)
            Chip(
              label: Text(e.key == 'success' ? '可以連線' : '備用路線', style: TextStyle(color: e.value.onContainer)),
              backgroundColor: e.value.container,
              side: BorderSide.none,
            ),
          Chip(
            label: Text('連不上', style: TextStyle(color: c.onErrorContainer)),
            backgroundColor: c.errorContainer,
            side: BorderSide.none,
          ),
        ]),
        const SizedBox(height: Space.l),
        Text('頁面標題 titleLarge', style: t.titleLarge),
        Text('列標題 titleMedium', style: t.titleMedium),
        Text('內文 bodyMedium：連線前會先診斷這台電腦能不能連上，連不上時會說明原因與下一步。', style: t.bodyMedium),
        Text('說明 bodySmall：MagicDNS 只出現在詳細資料。', style: t.bodySmall),
      ]),
    );
  }
}

/// 讓樣張裡的按鈕顯示聚焦狀態（同時只能有一個真正的焦點）。
WidgetStatesController _focused() => WidgetStatesController({WidgetState.focused});

void main() {
  final dir = Platform.environment['REMOGATE_SPECIMEN_DIR'];

  for (final width in [360.0, 411.0, 900.0, 1280.0]) {
    for (final b in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets('樣張 ${width.round()} ${b.name} ${scale}x 沒有溢位', (tester) async {
          FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTraditional;
          tester.view.physicalSize = Size(width, 1400) * 2;
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          final key = GlobalKey();
          await tester.pumpWidget(RepaintBoundary(
            key: key,
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: buildAppTheme(b),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: const _Specimen(),
            ),
          ));
          await tester.pump(const Duration(milliseconds: 300));
          expect(tester.takeException(), isNull);
          if (dir == null) return;
          await tester.runAsync(() async {
            final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
            final img = await boundary.toImage(pixelRatio: 2);
            final data = await img.toByteData(format: ui.ImageByteFormat.png);
            final f = File('$dir/specimen_${width.round()}_${b.name}_${scale}x.png');
            f.createSync(recursive: true);
            f.writeAsBytesSync(data!.buffer.asUint8List());
          });
        });
      }
    }
  }
}
