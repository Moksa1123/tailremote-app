// SPDX-License-Identifier: AGPL-3.0-only
// 電腦狀態（§2.4）：清單、詳細、診斷三處都用 [hostStatusOf] 判斷，用 [StatusLine] 顯示。
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../probe.dart';
import 'app_theme.dart';
import 'tokens.dart';

enum HostStatus {
  ready, // 可以連線
  readyWithIssues, // 可以連線，但有提醒（例如電腦沒開螢幕錄製權限）
  fallback, // 可以連線（備用路線）
  unreachable, // 連不上
  checking, // 檢查中
  unchecked; // 還沒檢查

  bool get canConnect => this != unreachable;
}

/// 全 App 唯一的狀態判斷。
HostStatus hostStatusOf(ProbeReport? r, {required bool checking}) {
  if (checking) return HostStatus.checking;
  if (r == null) return HostStatus.unchecked;
  if (!r.reachable) return HostStatus.unreachable;
  if (r.rescue) return HostStatus.fallback;
  if (r.issueCount > 0) return HostStatus.readyWithIssues;
  return HostStatus.ready;
}

/// 有提醒時依嚴重度說清楚會怎樣（毒舌第二階段建議）：
/// 沒有螢幕錄製權限 → 看不到畫面；缺輔助使用權限 → 只能看不能操作；其他才說「有 N 個提醒」。
/// 其餘提醒都列在詳細頁的診斷步驟裡。
String _issuesLabel(L10n l, ProbeReport? r) {
  final kinds = {for (final s in r?.steps ?? const <ProbeStep>[]) if (s.state != CheckState.ok && s.state != CheckState.info) s.kind};
  if (kinds.contains(StepKind.noScreenRecording)) return l.statusReadyNoScreen;
  if (kinds.contains(StepKind.noAccessibility)) return l.statusReadyViewOnly;
  return l.statusReadyIssues(r?.issueCount ?? 0);
}

extension HostStatusLook on HostStatus {
  /// 清單上的文字。[short] 用在詳細頁標題（不需要「點看原因」）。
  String label(L10n l, ProbeReport? r, {bool short = false}) => switch (this) {
        HostStatus.ready => r?.latencyMs != null ? l.statusReadyLatency(r!.latencyMs!) : l.statusReady,
        HostStatus.readyWithIssues => _issuesLabel(l, r),
        HostStatus.fallback => l.statusReadyFallback,
        HostStatus.unreachable => short ? l.statusUnreachableShort : l.statusUnreachable,
        HostStatus.checking => l.statusChecking,
        HostStatus.unchecked => l.statusUnchecked,
      };

  /// 形狀各不相同，不只靠顏色分辨。
  IconData? get icon => switch (this) {
        HostStatus.ready => Icons.check_circle_rounded,
        HostStatus.readyWithIssues => Icons.error_rounded,
        HostStatus.fallback => Icons.shield_rounded,
        HostStatus.unreachable => Icons.link_off_rounded,
        HostStatus.checking => null, // 轉圈
        HostStatus.unchecked => Icons.radio_button_unchecked_rounded,
      };

  Color color(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final s = StatusColors.of(context);
    return switch (this) {
      HostStatus.ready => s.success.color,
      HostStatus.readyWithIssues || HostStatus.fallback => s.warning.color,
      HostStatus.unreachable => c.error,
      HostStatus.checking || HostStatus.unchecked => c.onSurfaceVariant,
    };
  }
}

/// 診斷步驟的圖示（與狀態一致：形狀不同）。
IconData stepIcon(CheckState s) => switch (s) {
      CheckState.ok => Icons.check_circle_rounded,
      CheckState.warn => Icons.error_rounded,
      CheckState.fail => Icons.cancel_rounded,
      CheckState.info => Icons.info_rounded,
    };

Color stepColor(BuildContext context, CheckState s) => switch (s) {
      CheckState.ok => StatusColors.of(context).success.color,
      CheckState.warn => StatusColors.of(context).warning.color,
      CheckState.fail => Theme.of(context).colorScheme.error,
      CheckState.info => Theme.of(context).colorScheme.onSurfaceVariant,
    };

/// 「圖示＋文字」一行。圖示放在文字的第一行裡（字級放大時跟著變大、跟第一行對齊，換行也正常）。
/// 圖示不給報讀（§2.4），報讀只念文字。
class StatusLine extends StatelessWidget {
  const StatusLine({super.key, required this.text, required this.color, this.icon, this.spinning = false, this.style});
  final String text;
  final Color color;
  final IconData? icon;

  /// 檢查中：轉圈（減少動態時改成靜止圖示）。
  final bool spinning;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final base = style ?? Theme.of(context).textTheme.bodyMedium!;
    // WidgetSpan 裡的元件 Flutter 會自動依字級縮放，這裡用未縮放的大小。
    final size = (base.fontSize ?? 14) * 1.15;
    final Widget glyph = spinning
        ? (Motion.reduced(context)
            ? Icon(Icons.hourglass_top_rounded, size: size, color: color)
            : SizedBox.square(dimension: size * 0.85, child: CircularProgressIndicator(strokeWidth: 2, color: color)))
        : Icon(icon, size: size, color: color);
    return Text.rich(
      TextSpan(children: [
        if (spinning || icon != null) ...[
          WidgetSpan(alignment: PlaceholderAlignment.middle, child: ExcludeSemantics(child: glyph)),
          const WidgetSpan(child: SizedBox(width: Space.xs)),
        ],
        TextSpan(text: text),
      ]),
      style: base.copyWith(color: color),
    );
  }
}

/// 電腦狀態的 [StatusLine]。
class HostStatusLine extends StatelessWidget {
  const HostStatusLine({super.key, required this.status, required this.report, this.short = false, this.style});
  final HostStatus status;
  final ProbeReport? report;
  final bool short;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => StatusLine(
        text: status.label(L10n.of(context), report, short: short),
        color: status.color(context),
        icon: status.icon,
        spinning: status == HostStatus.checking,
        style: style,
      );
}
