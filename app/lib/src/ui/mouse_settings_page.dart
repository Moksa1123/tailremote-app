// SPDX-License-Identifier: AGPL-3.0-only
// 「滑鼠與觸控」設定頁：所有觸控相關選項集中一頁，每項一行白話說明，改了馬上套用，可一鍵恢復預設。
// 連線畫面的 ⋯ 選單和「設定」都能進來；從連線畫面進來時返回就看得到效果。
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../mouse_settings.dart';
import 'tokens.dart';

class MouseSettingsPage extends StatelessWidget {
  const MouseSettingsPage({super.key, this.settings});

  /// 測試可以換掉；正式版用全 App 共用的那一份。
  final MouseSettings? settings;

  @override
  Widget build(BuildContext context) {
    final s = settings ?? MouseSettings.instance;
    final l = L10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.mouseSettingsTitle)),
      body: ListenableBuilder(
        listenable: s,
        builder: (context, _) => _Body(s: s, l: l),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.s, required this.l});
  final MouseSettings s;
  final L10n l;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final margin = Breakpoint.of(context).pageMargin;
    final side = s.dock == MouseDockStyle.side;

    Widget section(String title, String desc, Widget control) => Padding(
          padding: EdgeInsets.fromLTRB(margin, Space.l, margin, Space.s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: t.titleMedium),
              const SizedBox(height: Space.xs),
              Text(desc, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
              const SizedBox(height: Space.m),
              control,
            ],
          ),
        );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(
          padding: const EdgeInsets.only(bottom: Space.xxl),
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(margin, Space.l, margin, 0),
              child: Text(l.mouseSettingsIntro, style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
            ),
            section(
              l.mouseDockTitle,
              side ? l.mouseDockSideDesc : l.mouseDockOriginalDesc,
              SegmentedButton<MouseDockStyle>(
                key: const Key('mouse-dock'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: MouseDockStyle.side, label: Text(l.mouseDockSide)),
                  ButtonSegment(value: MouseDockStyle.original, label: Text(l.mouseDockOriginal)),
                ],
                selected: {s.dock},
                onSelectionChanged: (v) => s.setDock(v.first),
              ),
            ),
            // 原樣的滑鼠大小由 TailRemote 決定，這裡只在貼邊長方形時能調。
            if (side)
              section(
                l.mouseSizeTitle,
                l.mouseSizeDesc,
                SegmentedButton<MouseDockSize>(
                  key: const Key('mouse-size'),
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(value: MouseDockSize.normal, label: Text(l.mouseSizeNormal)),
                    ButtonSegment(value: MouseDockSize.large, label: Text(l.mouseSizeLarge)),
                  ],
                  selected: {s.size},
                  onSelectionChanged: (v) => s.setSize(v.first),
                ),
              ),
            section(
              l.cursorSizeTitle,
              l.cursorSizeDesc,
              SegmentedButton<CursorSize>(
                key: const Key('cursor-size'),
                showSelectedIcon: false,
                segments: [
                  ButtonSegment(value: CursorSize.normal, label: Text(l.cursorSizeNormal)),
                  ButtonSegment(value: CursorSize.large, label: Text(l.cursorSizeLarge)),
                  ButtonSegment(value: CursorSize.xlarge, label: Text(l.cursorSizeXLarge)),
                ],
                selected: {s.cursor},
                onSelectionChanged: (v) => s.setCursor(v.first),
              ),
            ),
            const SizedBox(height: Space.s),
            SwitchListTile(
              key: const Key('tap-at-finger'),
              contentPadding: EdgeInsets.symmetric(horizontal: margin),
              title: Text(l.tapAtFingerTitle),
              subtitle: Text(l.tapAtFingerDesc),
              value: s.tapAtFinger,
              onChanged: s.setTapAtFinger,
            ),
            SwitchListTile(
              key: const Key('two-finger-pan'),
              contentPadding: EdgeInsets.symmetric(horizontal: margin),
              title: Text(l.twoFingerPanTitle),
              subtitle: Text(l.twoFingerPanDesc),
              value: s.twoFingerPan,
              onChanged: s.setTwoFingerPan,
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(margin, Space.l, margin, 0),
              child: Card.outlined(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(Space.l),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l.mouseGesturesTitle, style: t.titleSmall),
                      const SizedBox(height: Space.s),
                      Text(l.mouseGestures, style: t.bodyMedium?.copyWith(height: 1.6)),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(margin, Space.xl, margin, 0),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const Key('mouse-reset'),
                  onPressed: s.isDefault
                      ? null
                      : () {
                          s.reset();
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l.mouseResetDone)));
                        },
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: Text(l.mouseResetDefaults),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
