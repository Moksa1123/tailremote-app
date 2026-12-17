// SPDX-License-Identifier: AGPL-3.0-only
// 規格樣張：把主題、狀態表示法、按鈕與焦點框畫成圖，供評審看。
// 只有設定環境變數 REMOGATE_SPECIMEN_DIR 時才輸出圖（圖不放進 git）。
// 這是示意頁，不是實際畫面；字寬跟真機系統字不同，只當版面參考（§6）。
// 實際畫面完成後（第二階段起）要對實際畫面重跑同樣的寬度×淺深×字級組合。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/l10n/app_localizations.dart';
import 'package:remogate/src/ui/app_theme.dart';
import 'package:remogate/src/ui/locale.dart';
import 'package:remogate/src/ui/tokens.dart';

enum _Kind { success, warning, error, none }

class _Specimen extends StatelessWidget {
  const _Specimen();

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final s = StatusColors.of(context);
    final bp = Breakpoint.of(context);
    final statuses = <(String, IconData?, _Kind)>[
      (l.statusReadyLatency(32), Icons.check_circle_rounded, _Kind.success),
      (l.statusReadyFallback, Icons.shield_rounded, _Kind.warning),
      (l.statusUnreachable, Icons.link_off_rounded, _Kind.error),
      (l.statusChecking, null, _Kind.none),
      (l.statusUnchecked, Icons.radio_button_unchecked_rounded, _Kind.none),
    ];
    Color tone(_Kind k) => switch (k) {
          _Kind.success => s.success.color,
          _Kind.warning => s.warning.color,
          _Kind.error => c.error,
          _Kind.none => c.onSurfaceVariant,
        };
    return Material(
      color: c.surface,
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AppBar(title: Text(l.navComputers), actions: [
          IconButton(onPressed: () {}, tooltip: l.navHelp, icon: const Icon(Icons.help_outline_rounded)),
          IconButton(onPressed: () {}, tooltip: l.navSettings, icon: const Icon(Icons.settings_rounded)),
        ]),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: bp.pageMargin, vertical: Space.s),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${MediaQuery.sizeOf(context).width.round()} · ${bp.name} · ${MediaQuery.textScalerOf(context).scale(1)}x',
                style: t.bodySmall),
            const SizedBox(height: Space.s),
            for (final (label, icon, kind) in statuses)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.s),
                child: Card(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: Sizes.listRowMin),
                    child: ListTile(
                      leading: const Icon(Icons.laptop_rounded),
                      title: const Text('Studio MacBook'),
                      subtitle: Row(children: [
                        icon == null
                            ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                            : ExcludeSemantics(child: Icon(icon, size: 18, color: tone(kind))),
                        const SizedBox(width: Space.xs),
                        Flexible(child: Text(label, style: t.bodyMedium?.copyWith(color: tone(kind)))),
                      ]),
                      // 手機上點列＝連線（§3.2），右邊是「更多動作」，不是進下一頁的箭頭。
                      trailing: IconButton(onPressed: () {}, icon: const Icon(Icons.more_horiz_rounded)),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: Space.l),
            // 主要動作：實心；重要的次要動作：外框或 tonal；文字按鈕只用在對話框的「取消」這類固定位置。
            Wrap(spacing: Space.s, runSpacing: Space.s, children: [
              FilledButton(onPressed: () {}, child: Text(l.actionConnect)),
              OutlinedButton(onPressed: () {}, child: Text(l.actionDiagnose)),
              FilledButton.tonal(onPressed: () {}, child: Text(l.actionRetry)),
              TextButton(onPressed: () {}, child: Text(l.actionCancel)),
            ]),
            const SizedBox(height: Space.l),
            Text('focus', style: t.titleSmall),
            const SizedBox(height: Space.m),
            Wrap(spacing: Space.l, runSpacing: Space.l, children: [
              FilledButton(statesController: _focused(), onPressed: () {}, child: Text(l.actionConnect)),
              // 外框按鈕用真的焦點（statesController 假裝的聚焦對它無效）。
              OutlinedButton(autofocus: true, onPressed: () {}, child: Text(l.actionDiagnose)),
              FilledButton.tonal(statesController: _focused(), onPressed: () {}, child: Text(l.actionRetry)),
              IconButton(statesController: _focused(), onPressed: () {}, icon: const Icon(Icons.settings_rounded)),
              FocusRing(
                focused: true,
                child: Container(
                  width: 120,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: c.surfaceContainerHigh, borderRadius: BorderRadius.circular(Radii.list)),
                  child: const Text('row'),
                ),
              ),
            ]),
            const SizedBox(height: Space.l),
            Wrap(spacing: Space.s, runSpacing: Space.s, children: [
              for (final (label, sc) in [(l.statusReady, s.success), (l.statusReadyFallback, s.warning)])
                Chip(label: Text(label, style: TextStyle(color: sc.onContainer)), backgroundColor: sc.container, side: BorderSide.none),
              Chip(
                label: Text(l.statusUnreachable, style: TextStyle(color: c.onErrorContainer)),
                backgroundColor: c.errorContainer,
                side: BorderSide.none,
              ),
            ]),
            const SizedBox(height: Space.l),
            Text('titleLarge ${l.navComputers}', style: t.titleLarge),
            Text('titleMedium ${l.shortcutsTitle}', style: t.titleMedium),
            Text('bodyMedium ${l.fallbackRouteExplain}', style: t.bodyMedium),
            Text('bodySmall ${l.statusUnchecked}', style: t.bodySmall),
            const SizedBox(height: Space.l),
          ]),
        ),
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
          // 畫面設得很高、樣張不捲動：內容超出就會丟溢位錯誤；截圖只截內容高度。
          tester.view.physicalSize = Size(width, 5000) * 2;
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.reset);
          final key = GlobalKey();
          await tester.pumpWidget(MaterialApp(
            debugShowCheckedModeBanner: false,
            locale: appLocale,
            supportedLocales: const [appLocale],
            localizationsDelegates: appLocalizationsDelegates,
            theme: buildAppTheme(b),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Align(alignment: Alignment.topCenter, child: RepaintBoundary(key: key, child: const _Specimen())),
          ));
          await tester.pump(); // autofocus 在第一個 frame 之後才生效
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
