// SPDX-License-Identifier: AGPL-3.0-only
// 快捷鍵面板（舊版，第三階段從 viewer_page 搬出來；介面規劃書 §3.8 的重做排在後面，字串屆時移進 ARB）。
// 危險鍵（Ctrl+Alt+Del）不放在這裡：只在鍵盤列「更多鍵」裡，要長按才送出。
import 'package:material_ui/material_ui.dart';

import 'macro_page.dart';
import 'remote_input.dart';
import 'remote_keys.dart';

Future<void> showShortcutSheet(
  BuildContext context, {
  required HostOs os,
  required ValueChanged<HostOs> onOs,
  required List<Macro> macros,
  required Future<void> Function(KeyCombo) onCombo,
  required void Function(Macro) onMacro,
  required VoidCallback onPaste,
  required Future<void> Function() onMacrosChanged,
}) async {
  var current = os;
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
      final list = [for (final s in shortcutsFor(current)) if (!isCtrlAltDel(s.combo) && keyAvailable(s.combo, current)) s];
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), shrinkWrap: true, children: [
            Row(children: [
              Text('快捷鍵', style: Theme.of(ctx).textTheme.titleMedium),
              const Spacer(),
              SegmentedButton<HostOs>(
                segments: const [
                  ButtonSegment(value: HostOs.windows, label: Text('Windows')),
                  ButtonSegment(value: HostOs.macos, label: Text('Mac')),
                  ButtonSegment(value: HostOs.linux, label: Text('Linux')),
                ],
                selected: {current},
                showSelectedIcon: false,
                onSelectionChanged: (s) {
                  current = s.first;
                  onOs(current);
                  setSheet(() {});
                },
              ),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in list)
                ActionChip(
                  label: Text('${s.label}  ${comboLabel(s.combo, current)}'),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onCombo(s.combo);
                  },
                ),
            ]),
            const SizedBox(height: 16),
            Text('媒體', style: Theme.of(ctx).textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in mediaShortcuts)
                if (keyAvailable(s.combo, current)) ActionChip(label: Text(s.label), onPressed: () => onCombo(s.combo)),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              Text('我的巨集', style: Theme.of(ctx).textTheme.titleSmall),
              const Spacer(),
              TextButton.icon(
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('管理'),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MacroPage()));
                  await onMacrosChanged();
                },
              ),
            ]),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (macros.isEmpty) const Text('還沒有巨集，按「管理」新增。'),
              for (final m in macros)
                ActionChip(
                  avatar: const Icon(Icons.playlist_play, size: 18),
                  label: Text(m.name),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onMacro(m);
                  },
                ),
            ]),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.content_paste),
              title: const Text('把這台裝置的剪貼簿打進遠端'),
              subtitle: const Text('以文字輸入的方式送出，不經過電腦的剪貼簿'),
              onTap: () {
                Navigator.pop(ctx);
                onPaste();
              },
            ),
          ]),
        ),
      );
    }),
  );
}

String comboLabel(KeyCombo c, HostOs os) {
  final parts = [for (final m in c.mods) modLabel(m, os).split(' ').first];
  var key = c.code
      .replaceFirst(RegExp(r'^Key'), '')
      .replaceFirst(RegExp(r'^Digit'), '')
      .replaceFirst('Escape', 'Esc')
      .replaceFirst('MetaLeft', modLabel(Mod.meta, os).split(' ').first);
  if (key.startsWith('Arrow')) key = {'ArrowUp': '↑', 'ArrowDown': '↓', 'ArrowLeft': '←', 'ArrowRight': '→'}[key] ?? key;
  return [...parts, key].join('+');
}
