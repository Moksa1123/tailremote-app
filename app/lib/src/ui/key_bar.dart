// SPDX-License-Identifier: AGPL-3.0-only
// 鍵盤列（介面規劃書 §3.7、第三階段補充 §2、§5）。
// - 修飾鍵三種狀態：關／用一次／鎖住；點一下＝用一次（再點取消），長按＝鎖住，鎖住時點一下＝解除。
// - 修飾鍵只套用在鍵盤列上的按鍵；打字框送純文字（§5-1）。
// - 依遠端作業系統隱藏送不到的鍵；Ctrl+Alt+Del 只給 Windows，要長按到圓圈填滿（危險鍵）。
// - 每鍵最小 48×48、間距 8；放不下就橫向捲動，兩端淡出提示還有鍵。只有這裡把字級上限鎖在 1.3。
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../remote_input.dart';
import '../remote_keys.dart';
import 'tokens.dart';

enum ModState { off, once, locked }

/// 修飾鍵狀態（放在 App 端；按下一般鍵時才整串送出）。
class Modifiers extends ChangeNotifier {
  final Map<Mod, ModState> _s = {for (final m in Mod.values) m: ModState.off};

  ModState of(Mod m) => _s[m]!;
  List<Mod> get active => [
    for (final m in Mod.values)
      if (_s[m] != ModState.off) m,
  ];
  bool get anyActive => _s.values.any((v) => v != ModState.off);

  void tap(Mod m) {
    _s[m] = _s[m] == ModState.off ? ModState.once : ModState.off;
    notifyListeners();
  }

  void toggleLock(Mod m) {
    _s[m] = _s[m] == ModState.locked ? ModState.off : ModState.locked;
    notifyListeners();
  }

  /// 送出一個鍵之後：「用一次」的清掉，鎖住的保留。
  void consumeOnce() {
    var changed = false;
    for (final m in Mod.values) {
      if (_s[m] == ModState.once) {
        _s[m] = ModState.off;
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }
}

String modName(Mod m, HostOs? os) => switch (m) {
  Mod.ctrl => os == HostOs.macos ? '⌃' : 'Ctrl',
  Mod.alt => os == HostOs.macos ? '⌥' : 'Alt',
  Mod.shift => os == HostOs.macos ? '⇧' : 'Shift',
  Mod.meta => switch (os) {
    HostOs.macos => '⌘',
    HostOs.linux => 'Super',
    _ => 'Win',
  },
};

/// 報讀用的完整名稱（符號鍵不能只念符號）。
String modSpoken(Mod m, HostOs? os) => switch (m) {
  Mod.ctrl => 'Control',
  Mod.alt => os == HostOs.macos ? 'Option' : 'Alt',
  Mod.shift => 'Shift',
  Mod.meta => switch (os) {
    HostOs.macos => 'Command',
    HostOs.linux => 'Super',
    _ => 'Windows',
  },
};

class KeyBar extends StatefulWidget {
  const KeyBar({super.key, required this.os, required this.modifiers, required this.onCombo, required this.onText});

  final HostOs? os;
  final Modifiers modifiers;
  final Future<void> Function(KeyCombo combo) onCombo;

  /// 純文字；[enter] 為真時送完再按 Enter。回傳是否送出成功（成功才清空）。
  final Future<bool> Function(String text, {required bool enter}) onText;

  @override
  State<KeyBar> createState() => _KeyBarState();
}

class _KeyBarState extends State<KeyBar> {
  final _text = TextEditingController();
  bool _fn = false, _more = false, _enterAfter = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _key(String code) async {
    final combo = KeyCombo(code, widget.modifiers.active);
    widget.modifiers.consumeOnce();
    HapticFeedback.selectionClick();
    await widget.onCombo(combo);
  }

  Future<void> _send() async {
    final ok = await widget.onText(_text.text, enter: _enterAfter);
    if (ok) _text.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final c = Theme.of(context).colorScheme;
    final os = widget.os;
    Widget k(String label, String code, {String? spoken, IconData? icon}) =>
        keyAvailable(KeyCombo(code), os) ? _Key(label: label, spoken: spoken, icon: icon, onPressed: () => _key(code)) : const SizedBox.shrink();

    final row1 = <Widget>[
      for (final m in Mod.values) _ModKey(mod: m, os: os, modifiers: widget.modifiers),
      k('Esc', 'Escape'),
      k('Tab', 'Tab'),
      k('↑', 'ArrowUp', spoken: l.keyArrowUp),
      k('↓', 'ArrowDown', spoken: l.keyArrowDown),
      k('←', 'ArrowLeft', spoken: l.keyArrowLeft),
      k('→', 'ArrowRight', spoken: l.keyArrowRight),
      k('', 'Backspace', spoken: l.keyBackspace, icon: Icons.backspace_outlined),
      k('Enter', 'Enter'),
      _Toggle(label: l.keyFn, value: _fn, onChanged: (v) => setState(() => _fn = v)),
      _Toggle(label: l.keyMore, value: _more, onChanged: (v) => setState(() => _more = v)),
    ];
    const cad = KeyCombo('Delete', [Mod.ctrl, Mod.alt]);
    final moreRow = <Widget>[
      k('Home', 'Home'),
      k('End', 'End'),
      k('PgUp', 'PageUp'),
      k('PgDn', 'PageDown'),
      k('Del', 'Delete'),
      k('Ins', 'Insert'),
      k('PrtSc', 'PrintScreen'),
      if (keyAvailable(cad, os))
        HoldKey(
          label: 'Ctrl+Alt+Del',
          onSend: () async {
            final messenger = ScaffoldMessenger.maybeOf(context);
            await widget.onCombo(cad);
            messenger?.showSnackBar(SnackBar(content: Text(l.keyCadSent)));
          },
        ),
    ];

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Semantics(
        container: true,
        label: l.keyBarLabel,
        explicitChildNodes: true,
        child: Material(
          color: c.surfaceContainer,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.s),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ScrollRow(children: row1),
                  if (_fn) ...[
                    const SizedBox(height: Space.s),
                    _ScrollRow(children: [for (var i = 1; i <= 12; i++) k('F$i', 'F$i')]),
                  ],
                  if (_more) ...[const SizedBox(height: Space.s), _ScrollRow(children: moreRow)],
                  ListenableBuilder(
                    listenable: widget.modifiers,
                    builder: (context, _) => widget.modifiers.anyActive
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, 0),
                            child: Semantics(
                              liveRegion: true,
                              child: Text(l.keyModHint, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: Space.s),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: Space.s),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _text,
                            minLines: 1,
                            maxLines: 3,
                            textInputAction: TextInputAction.send,
                            decoration: InputDecoration(isDense: true, hintText: l.keyTypeHint),
                            onSubmitted: (_) => _send(),
                          ),
                        ),
                        const SizedBox(width: Space.s),
                        FilterChip(label: Text(l.keyEnterAfter), selected: _enterAfter, onSelected: (v) => setState(() => _enterAfter = v)),
                        const SizedBox(width: Space.xs),
                        IconButton.filled(tooltip: l.keySendText, onPressed: _send, icon: const Icon(Icons.send_rounded)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 一般鍵。
class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onPressed, this.spoken, this.icon});
  final String label;
  final IconData? icon;
  final String? spoken;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final b = OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(Sizes.touchTarget, Sizes.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: Space.m),
      ),
      onPressed: onPressed,
      child: spoken == null ? Text(label) : ExcludeSemantics(child: icon != null ? Icon(icon, size: 20) : Text(label)),
    );
    return spoken == null ? b : Semantics(label: spoken, child: b);
  }
}

/// Fn、更多鍵：展開開關。用展開／收起箭頭（不用勾，勾看起來像「已完成」），報讀念「已展開／已收合」。
class _Toggle extends StatelessWidget {
  const _Toggle({required this.label, required this.value, required this.onChanged});
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: Semantics(
        expanded: value,
        child: ActionChip(
          avatar: Icon(value ? Icons.expand_less_rounded : Icons.expand_more_rounded),
          label: Text(label),
          onPressed: () => onChanged(!value),
          backgroundColor: value ? c.secondaryContainer : null,
          materialTapTargetSize: MaterialTapTargetSize.padded,
        ),
      ),
    );
  }
}

class _ModKey extends StatelessWidget {
  const _ModKey({required this.mod, required this.os, required this.modifiers});
  final Mod mod;
  final HostOs? os;
  final Modifiers modifiers;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final c = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: modifiers,
      builder: (context, _) {
        final s = modifiers.of(mod);
        final label = ExcludeSemantics(child: Text(modName(mod, os))); // 報讀念完整名稱
        const size = Size(Sizes.touchTarget, Sizes.touchTarget);
        const pad = EdgeInsets.symmetric(horizontal: Space.m);
        final Widget button = switch (s) {
          ModState.off => OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: size, padding: pad),
            onPressed: () => modifiers.tap(mod),
            onLongPress: () => _lock(),
            child: label,
          ),
          ModState.once => FilledButton(
            style: FilledButton.styleFrom(minimumSize: size, padding: pad),
            onPressed: () => modifiers.tap(mod),
            onLongPress: () => _lock(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                label,
                const SizedBox(width: Space.xs),
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(color: c.onPrimary, shape: BoxShape.circle),
                ),
              ],
            ),
          ),
          ModState.locked => FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: size,
              padding: pad,
              side: BorderSide(color: c.onSurface, width: 3),
            ),
            onPressed: () => modifiers.toggleLock(mod),
            onLongPress: () => _lock(),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                label,
                const SizedBox(width: Space.xs),
                const Icon(Icons.lock_rounded, size: 16),
              ],
            ),
          ),
        };
        final locked = s == ModState.locked;
        return MergeSemantics(
          child: Semantics(
            label: modSpoken(mod, os),
            value: switch (s) {
              ModState.off => l.keyModOff,
              ModState.once => l.keyModOnce,
              ModState.locked => l.keyModLocked,
            },
            onLongPressHint: locked ? l.keyModUnlock : l.keyModLock,
            customSemanticsActions: {CustomSemanticsAction(label: locked ? l.keyModUnlock : l.keyModLock): _lock},
            child: button,
          ),
        );
      },
    );
  }

  void _lock() {
    HapticFeedback.mediumImpact();
    modifiers.toggleLock(mod);
  }
}

/// 危險鍵：手指或滑鼠要按住到圓圈填滿才送出；點一下只顯示提示。
/// 鍵盤（Enter／空白鍵）與報讀改成先跳確認（拖曳／長按的替代方式）。
class HoldKey extends StatefulWidget {
  const HoldKey({super.key, required this.label, required this.onSend, this.hold = const Duration(milliseconds: 900)});
  final String label;
  final Future<void> Function() onSend;
  final Duration hold;

  @override
  State<HoldKey> createState() => _HoldKeyState();
}

class _HoldKeyState extends State<HoldKey> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.hold)..addStatusListener(_onStatus);
  bool _pointer = false, _sent = false;
  final _tip = GlobalKey<TooltipState>();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _onStatus(AnimationStatus s) {
    if (s == AnimationStatus.completed && !_sent) {
      _sent = true;
      HapticFeedback.heavyImpact();
      widget.onSend();
    }
  }

  void _down() {
    _pointer = true;
    _sent = false;
    _c.forward(from: 0);
  }

  void _up() {
    if (!_sent) _c.reverse();
  }

  Future<void> _activate() async {
    if (_pointer) {
      _pointer = false;
      // 提示放在鍵旁邊（不用 SnackBar，免得蓋住鍵盤列）。
      if (!_sent) _tip.currentState?.ensureTooltipVisible();
      _c.reset();
      return;
    }
    await _confirm();
  }

  Future<void> _confirm() async {
    final l = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.keySendNamed(widget.label)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.actionCancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l.keySendNamed(widget.label))),
        ],
      ),
    );
    if (ok == true) await widget.onSend();
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final c = Theme.of(context).colorScheme;
    return Semantics(
      customSemanticsActions: {CustomSemanticsAction(label: l.keySendNamed(widget.label)): widget.onSend},
      child: Tooltip(
        key: _tip,
        message: l.keyHoldToSend,
        triggerMode: TooltipTriggerMode.manual,
        showDuration: const Duration(seconds: 2),
        child: Listener(
          onPointerDown: (_) => _down(),
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(Sizes.touchTarget, Sizes.touchTarget),
              padding: const EdgeInsets.symmetric(horizontal: Space.m),
              foregroundColor: c.error,
              side: BorderSide(color: c.error),
            ),
            onPressed: _activate,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 18,
                  child: AnimatedBuilder(
                    animation: _c,
                    builder: (context, _) =>
                        CircularProgressIndicator(value: _c.value, strokeWidth: 3, backgroundColor: c.error.withValues(alpha: 0.2), color: c.error),
                  ),
                ),
                const SizedBox(width: Space.s),
                Text(widget.label),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 橫向捲動的一列：左右還有內容時兩端淡出。
class _ScrollRow extends StatefulWidget {
  const _ScrollRow({required this.children});
  final List<Widget> children;

  @override
  State<_ScrollRow> createState() => _ScrollRowState();
}

class _ScrollRowState extends State<_ScrollRow> {
  final _sc = ScrollController();
  bool _start = false, _end = false;

  @override
  void initState() {
    super.initState();
    _sc.addListener(_update);
    WidgetsBinding.instance.addPostFrameCallback((_) => _update());
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  void _update() {
    if (!mounted || !_sc.hasClients) return;
    final p = _sc.position;
    final s = p.pixels > 1, e = p.pixels < p.maxScrollExtent - 1;
    if (s != _start || e != _end) {
      setState(() {
        _start = s;
        _end = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final children = [
      for (final w in widget.children)
        if (w is! SizedBox) w,
    ];
    final row = NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _update());
        return false;
      },
      child: SingleChildScrollView(
        controller: _sc,
        primary: false,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: Space.s),
        child: Row(
          children: [
            for (final (i, w) in children.indexed)
              Padding(
                padding: EdgeInsetsDirectional.only(end: i == children.length - 1 ? 0 : Space.s),
                child: w,
              ),
          ],
        ),
      ),
    );
    if (!_start && !_end) return row;
    return ShaderMask(
      shaderCallback: (r) => LinearGradient(
        colors: [_start ? Colors.transparent : Colors.black, Colors.black, Colors.black, _end ? Colors.transparent : Colors.black],
        stops: [0, 24 / r.width, 1 - 24 / r.width, 1],
      ).createShader(r),
      blendMode: BlendMode.dstIn,
      child: row,
    );
  }
}
