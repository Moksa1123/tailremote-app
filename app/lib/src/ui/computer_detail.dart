// SPDX-License-Identifier: AGPL-3.0-only
// 電腦詳細（§3.4）：寬螢幕右欄，或手機上從「看原因」「⋯ › 診斷」進入的整頁。
// 本頁唯一的實心按鈕是「連線」。
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../hosts.dart';
import '../probe.dart';
import 'app_theme.dart';
import 'computer_row.dart';
import 'status.dart';
import 'text.dart';
import 'tokens.dart';

final bool isAndroidDevice = !kIsWeb && defaultTargetPlatform == TargetPlatform.android && Platform.isAndroid;

class ComputerDetail extends StatelessWidget {
  ComputerDetail({
    super.key,
    required this.entry,
    required this.report,
    required this.status,
    required this.lastConnected,
    required this.onConnect,
    required this.onDiagnose,
    required this.onAction,
    this.showName = true,
    bool? showUnlock,
  }) : showUnlock = showUnlock ?? isAndroidDevice;

  /// 顯示「登入密碼」（一鍵解鎖第一期只做 Android）。
  final bool showUnlock;

  final HostEntry entry;
  final ProbeReport? report;
  final HostStatus status;
  final DateTime? lastConnected;
  final VoidCallback onConnect, onDiagnose;
  final void Function(ComputerAction) onAction;

  /// 整頁時名稱已在標題列，這裡就不重複。
  final bool showName;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final r = report;
    final s = r?.summary;
    final bp = Breakpoint.of(context);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final unreachable = status == HostStatus.unreachable;

    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: Space.xl, bottom: Space.s),
          child: Semantics(header: true, child: Text(title, style: t.titleSmall?.copyWith(color: c.onSurfaceVariant))),
        );

    final infoRows = <(String, String)>[
      (l.infoMode, entry.isDirect ? l.modeDirect : l.modeTailscale),
      (l.infoOs, osName(s?.platform) ?? l.infoUnknown),
      (l.infoVersion, s?.version ?? l.infoUnknown),
      (l.infoLastConnected, lastConnected == null ? l.infoNeverConnected : l.when(lastConnected!)),
    ];

    return ListView(
      padding: EdgeInsets.fromLTRB(bp.pageMargin, Space.l, bp.pageMargin, Space.xxl + bottom),
      children: [
        // 標題區
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ExcludeSemantics(child: Icon(computerIcon(s?.platform), size: 32, color: c.onSurfaceVariant)),
          const SizedBox(width: Space.l),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (showName) Semantics(header: true, child: Text(entry.name, style: t.titleLarge)),
              HostStatusLine(status: status, report: r, short: true),
            ]),
          ),
        ]),
        const SizedBox(height: Space.l),
        // 連不上時主要動作改成「重新診斷」；「連線」仍可按（診斷也可能誤判，不把路堵死）。
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: unreachable
              ? Wrap(spacing: Space.s, runSpacing: Space.s, children: [
                  FilledButton.icon(onPressed: onDiagnose, icon: const Icon(Icons.refresh_rounded), label: Text(l.actionDiagnoseAgain)),
                  OutlinedButton.icon(onPressed: onConnect, icon: const Icon(Icons.play_arrow_rounded), label: Text(l.actionConnect)),
                ])
              : FilledButton.icon(
                  onPressed: onConnect,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(l.actionConnect),
                ),
        ),

        // 結論
        if (status == HostStatus.checking && r == null) ...[
          section(l.whyTitle),
          Text(l.diagnosing, style: t.bodyMedium),
        ] else if (r == null) ...[
          section(l.whyTitle),
          Text(l.notDiagnosed, style: t.bodyMedium),
          const SizedBox(height: Space.m),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(onPressed: onDiagnose, icon: const Icon(Icons.troubleshoot_rounded), label: Text(l.actionDiagnose)),
          ),
        ] else ...[
          section(l.whyTitle),
          Builder(builder: (context) {
            final w = l.why(r.verdict);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(w.text, style: t.bodyLarge),
              if (w.detail != null) DetailsToggle(text: w.detail!),
            ]);
          }),
          section(l.stepsTitle),
          for (final (i, step) in r.steps.indexed) StepRow(step: step, last: i == r.steps.length - 1),
          if (!unreachable) ...[
            const SizedBox(height: Space.m),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: status == HostStatus.checking ? null : onDiagnose,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l.actionDiagnoseAgain),
              ),
            ),
          ],
        ],

        // 其他
        section(l.otherTitle),
        if (s?.updateAvailable != null)
          Padding(
            padding: const EdgeInsets.only(bottom: Space.s),
            child: StatusLine(
              text: l.updateAvailable(s!.updateAvailable!),
              color: c.onSurface,
              icon: Icons.system_update_alt_rounded,
            ),
          ),
        for (final (k, v) in infoRows) _InfoRow(label: k, value: v),
        _InfoRow(label: l.infoUrl, value: entry.viewerUri.toString(), selectable: true),
        const SizedBox(height: Space.l),
        Wrap(spacing: Space.s, runSpacing: Space.s, children: [
          OutlinedButton.icon(onPressed: () => onAction(ComputerAction.qr), icon: const Icon(Icons.qr_code_2_rounded), label: Text(l.actionQr)),
          OutlinedButton.icon(onPressed: () => onAction(ComputerAction.rename), icon: const Icon(Icons.edit_rounded), label: Text(l.actionRename)),
          // 一鍵解鎖第一期只做 Android（§9.4）。
          if (showUnlock)
            OutlinedButton.icon(
              key: const Key('detail-password'),
              onPressed: () => onAction(ComputerAction.password),
              icon: const Icon(Icons.key_rounded),
              label: Text(l.unlockSettingsTitle),
            ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: c.error),
            onPressed: () => onAction(ComputerAction.delete),
            icon: const Icon(Icons.delete_outline_rounded),
            label: Text(l.actionDelete),
          ),
        ]),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.selectable = false});
  final String label, value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    // 窄或字級大時標籤在上、值在下；寬時左右排。
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.xs),
      child: MergeSemantics(
        child: Wrap(spacing: Space.l, children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 120),
            child: Text(label, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
          ),
          selectable ? SelectableText(value, style: t.bodyMedium) : Text(value, style: t.bodyMedium),
        ]),
      ),
    );
  }
}

/// 診斷步驟（時間軸）：圖示＋白話標題；提示預設顯示；技術細節收在「詳細資料」。
class StepRow extends StatelessWidget {
  const StepRow({super.key, required this.step, required this.last});
  final ProbeStep step;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final text = l.step(step);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 28,
          child: Column(children: [
            ExcludeSemantics(child: Icon(stepIcon(step.state), color: stepColor(context, step.state), size: 22)),
            if (!last)
              Expanded(
                child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: Space.xs), color: c.outlineVariant),
              ),
          ]),
        ),
        const SizedBox(width: Space.m),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : Space.l, top: 1),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(text.title, style: t.titleSmall),
              if (text.hint != null) ...[
                const SizedBox(height: 2),
                Text(text.hint!, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
              ],
              if (text.detail != null) DetailsToggle(text: text.detail!),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// 「詳細資料」展開／收合。技術字眼（IP、HTTP 狀態、原始錯誤）只放這裡（§4）。
class DetailsToggle extends StatefulWidget {
  const DetailsToggle({super.key, required this.text});
  final String text;
  @override
  State<DetailsToggle> createState() => _DetailsToggleState();
}

class _DetailsToggleState extends State<DetailsToggle> {
  bool _open = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(
        expanded: _open,
        child: FocusRing(
          focused: _focused,
          radius: Radii.chip,
          child: InkWell(
          borderRadius: BorderRadius.circular(Radii.chip),
          onFocusChange: (f) => setState(() => _focused = f),
          onTap: () => setState(() => _open = !_open),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: Sizes.touchTarget),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(l.actionShowDetails, style: t.labelLarge?.copyWith(color: c.primary, decoration: TextDecoration.underline)),
              ExcludeSemantics(child: Icon(_open ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: c.primary)),
            ]),
          ),
        ),
        ),
      ),
      AnimatedSize(
        duration: Motion.of(context, Motion.short),
        alignment: Alignment.topLeft,
        child: _open
            ? Container(
                width: double.infinity,
                padding: const EdgeInsets.all(Space.m),
                decoration: BoxDecoration(color: c.surfaceContainerHigh, borderRadius: BorderRadius.circular(Radii.chip)),
                child: SelectableText(widget.text, style: t.bodySmall?.copyWith(color: c.onSurface)),
              )
            : const SizedBox(width: double.infinity),
      ),
    ]);
  }
}

/// 複製網址並提示。
Future<void> copyUrl(BuildContext context, HostEntry e) async {
  await Clipboard.setData(ClipboardData(text: e.viewerUri.toString()));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).copiedSnack)));
}
