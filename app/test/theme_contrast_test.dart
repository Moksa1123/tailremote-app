// SPDX-License-Identifier: AGPL-3.0-only
// 驗算主題顏色的 WCAG 2.2 AA 對比（介面規劃書 §2.2、§5）：文字 4.5:1、非文字 3:1。
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/src/ui/app_theme.dart';

double _lin(double c) => c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
double _lum(Color c) => 0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);
double contrast(Color a, Color b) {
  final x = _lum(a), y = _lum(b);
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

String hex(Color c) => '#${(c.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase()}';

void main() {
  for (final b in Brightness.values) {
    group('$b', () {
      final c = buildColorScheme(b);
      final s = StatusColors.forBrightness(b);
      // 全部會拿來當底色的 surface 層級（對話框 High、選單與面板 High／Highest）。
      final surfaces = {
        'surface': c.surface,
        'surfaceContainerLowest': c.surfaceContainerLowest,
        'surfaceContainerLow': c.surfaceContainerLow,
        'surfaceContainer': c.surfaceContainer,
        'surfaceContainerHigh': c.surfaceContainerHigh,
        'surfaceContainerHighest': c.surfaceContainerHighest,
      };

      void expectAtLeast(String name, Color fg, Color bg, double min) {
        final r = contrast(fg, bg);
        // 數值會印出來，記進 docs/設計規格.md。
        // ignore: avoid_print
        print('${b.name.padRight(5)} ${name.padRight(42)} ${hex(fg)} on ${hex(bg)}  ${r.toStringAsFixed(2)}:1');
        expect(r, greaterThanOrEqualTo(min), reason: '$name 對比 ${r.toStringAsFixed(2)} 小於 $min');
      }

      test('狀態色 success／warning 四色配對（文字 4.5:1）', () {
        for (final e in {'success': s.success, 'warning': s.warning}.entries) {
          expectAtLeast('${e.key} onColor/color', e.value.onColor, e.value.color, 4.5);
          expectAtLeast('${e.key} onContainer/container', e.value.onContainer, e.value.container, 4.5);
          for (final sf in surfaces.entries) {
            expectAtLeast('${e.key} color/${sf.key}（文字）', e.value.color, sf.value, 4.5);
          }
        }
      });

      test('錯誤色與一般文字（4.5:1）', () {
        for (final sf in surfaces.entries) {
          expectAtLeast('error/${sf.key}', c.error, sf.value, 4.5);
          expectAtLeast('onSurface/${sf.key}', c.onSurface, sf.value, 4.5);
          expectAtLeast('onSurfaceVariant/${sf.key}', c.onSurfaceVariant, sf.value, 4.5);
          expectAtLeast('primary/${sf.key}', c.primary, sf.value, 4.5);
        }
        expectAtLeast('onPrimary/primary', c.onPrimary, c.primary, 4.5);
        expectAtLeast('onPrimaryContainer/primaryContainer', c.onPrimaryContainer, c.primaryContainer, 4.5);
        expectAtLeast('onSecondaryContainer/secondaryContainer', c.onSecondaryContainer, c.secondaryContainer, 4.5);
        expectAtLeast('onErrorContainer/errorContainer', c.onErrorContainer, c.errorContainer, 4.5);
      });

      test('非文字（3:1）：焦點框、外框、選取指示', () {
        for (final sf in surfaces.entries) {
          // 焦點框與元件之間留 2dp 空隙，空隙是 surface，所以框只需對各層 surface 達 3:1。
          expectAtLeast('焦點框 primary/${sf.key}', c.primary, sf.value, 3);
          expectAtLeast('外框 outline/${sf.key}', c.outline, sf.value, 3);
          // 選取狀態一律要有形狀（4dp 色條或勾），不能只換底色；色條／勾用 primary。
          expectAtLeast('選取指示 primary/${sf.key}', c.primary, sf.value, 3);
        }
        // 選取中的列底色若用 secondaryContainer，上面的色條／勾也要清楚。
        expectAtLeast('選取指示 primary/secondaryContainer', c.primary, c.secondaryContainer, 3);
      });
    });
  }
}
