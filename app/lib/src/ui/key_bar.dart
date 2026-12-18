// SPDX-License-Identifier: AGPL-3.0-only
// 鍵盤列（介面規劃書 §3.7、第三階段補充 §2、§5）。
// - 修飾鍵三種狀態：關／用一次／鎖住；點一下＝用一次，300ms 內再點＝鎖住，鎖住時點一下＝解除；長按 Ctrl／⌘＝快捷鍵。
// - 這個檔是平板的鍵盤列；手機用 key_pill.dart 的 pill（§7）。
// - 修飾鍵只套用在鍵盤列上的按鍵；打字框送純文字（§5-1）。
// - 依遠端作業系統隱藏送不到的鍵；Ctrl+Alt+Del 只給 Windows，要長按到圓圈填滿（危險鍵）。
// - 每鍵最小 48×48、間距 8；放不下就橫向捲動，兩端淡出提示還有鍵。只有這裡把字級上限鎖在 1.3。
import 'dart:async';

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

  void set(Mod m, ModState v) {
    _s[m] = v;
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

/// Mac 修飾鍵在 pill 裡符號下面的小字（§9.2-F）。
const macModCaption = {Mod.ctrl: 'Ctrl', Mod.alt: 'Opt', Mod.shift: 'Shift', Mod.meta: 'Cmd'};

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
  const KeyBar({super.key, required this.os, required this.modifiers, required this.onCombo, required this.onText, this.onShortcuts});

  final HostOs? os;
  final Modifiers modifiers;
  final Future<void> Function(KeyCombo combo) onCombo;

  /// 純文字；[enter] 為真時送完再按 Enter。回傳是否送出成功（成功才清空）。
  final Future<bool> Function(String text, {required bool enter}) onText;

  /// 長按 Ctrl／⌘ 開快捷鍵面板。
  final VoidCallback? onShortcuts;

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
      for (final m in Mod.values)
        ModKey(
          mod: m,
          os: os,
          modifiers: widget.modifiers,
          onLongPress: m == Mod.ctrl || m == Mod.meta ? widget.onShortcuts : null,
          longPressHint: m == Mod.ctrl || m == Mod.meta ? l.viewerShortcuts : null,
        ),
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
                  FadingScroll(children: row1),
                  if (_fn) ...[
                    const SizedBox(height: Space.s),
                    FadingScroll(children: [for (var i = 1; i <= 12; i++) k('F$i', 'F$i')]),
                  ],
                  if (_more) ...[const SizedBox(height: Space.s), FadingScroll(children: moreRow)],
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

/// 修飾鍵（手機 pill 與平板鍵盤列共用）。
/// - 點一下＝用一次（立刻生效，不等第二下）；300ms 內再點一下＝鎖住；鎖住時點一下＝解除。
///   不用 onDoubleTap：那會讓每次單擊延遲 300ms，報讀時「點兩下」又等於啟動（規劃書 §3.7 v0.3）。
/// - 長按：交給 [onLongPress]（Ctrl／⌘ 開快捷鍵面板）；沒給就是鎖住。
/// - 報讀：value 念狀態，自訂動作「鎖住／解除鎖住」跟手勢無關。
class ModKey extends StatefulWidget {
  const ModKey({super.key, required this.mod, required this.os, required this.modifiers, this.onLongPress, this.longPressHint, this.compact = false});
  final Mod mod;
  final HostOs? os;
  final Modifiers modifiers;
  final VoidCallback? onLongPress;
  final String? longPressHint;

  /// pill 用：固定 48×48，字放不下就縮小，不溢位。
  final bool compact;

  static const secondTap = Duration(milliseconds: 300);

  @override
  State<ModKey> createState() => _ModKeyState();
}

class _ModKeyState extends State<ModKey> {
  Timer? _window; // 第一下之後 300ms 內再點＝鎖住

  @override
  void dispose() {
    _window?.cancel();
    super.dispose();
  }

  void _tap() {
    final m = widget.modifiers;
    final s = m.of(widget.mod);
    if (s == ModState.locked) {
      m.set(widget.mod, ModState.off);
      _window?.cancel();
      return;
    }
    if (s == ModState.once && (_window?.isActive ?? false)) {
      _window!.cancel();
      HapticFeedback.mediumImpact();
      m.set(widget.mod, ModState.locked);
      return;
    }
    m.tap(widget.mod);
    _window?.cancel();
    if (m.of(widget.mod) == ModState.once) _window = Timer(ModKey.secondTap, () {});
  }

  void _lock() {
    HapticFeedback.mediumImpact();
    widget.modifiers.toggleLock(widget.mod);
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final c = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: widget.modifiers,
      builder: (context, _) {
        final s = widget.modifiers.of(widget.mod);
        Widget text = ExcludeSemantics(child: Text(modName(widget.mod, widget.os))); // 報讀念完整名稱
        // Mac 的 ⌃⌥⌘ 單看符號很多人不認得，⌃ 又小得像 ^：pill 裡符號放大、下面加一行小字（§9.2-F）。
        // 整顆仍是 48×48，放不下就一起縮小，pill 不會變高。
        final caption = widget.compact && widget.os == HostOs.macos ? macModCaption[widget.mod] : null;
        if (caption != null) {
          text = ExcludeSemantics(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(modName(widget.mod, widget.os), style: const TextStyle(fontSize: 20, height: 1.1)),
                Text(caption, style: const TextStyle(fontSize: 11, height: 1.1)),
              ],
            ),
          );
        }
        if (widget.compact) text = FittedBox(fit: BoxFit.scaleDown, child: text);
        const size = Size(Sizes.touchTarget, Sizes.touchTarget);
        final pad = EdgeInsets.symmetric(horizontal: widget.compact ? Space.xs : Space.m);
        // pill 裡每顆固定 48×48，字放不下就縮小（不撐寬、不溢位）。
        final fixed = widget.compact ? size : null;
        final longPress = widget.onLongPress ?? _lock;
        // 狀態標記：用一次＝小圓點；鎖住＝鎖頭＋底線（不只靠顏色）。
        Widget marked(Widget mark) => widget.compact
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: text),
                  mark,
                ],
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  text,
                  const SizedBox(width: Space.xs),
                  mark,
                ],
              );
        final Widget button = switch (s) {
          // pill 裡沒按時跟 Esc／Tab 一樣是純文字（北鼻：外框太醜）；狀態靠實心底、圓點、鎖頭分辨。
          // 平板鍵盤列保留外框：一整排鍵裡要看得出哪幾顆是修飾鍵。
          ModState.off when widget.compact => TextButton(
            style: TextButton.styleFrom(minimumSize: size, fixedSize: fixed, padding: pad),
            onPressed: _tap,
            onLongPress: longPress,
            child: text,
          ),
          ModState.off => OutlinedButton(
            style: OutlinedButton.styleFrom(minimumSize: size, fixedSize: fixed, padding: pad),
            onPressed: _tap,
            onLongPress: longPress,
            child: text,
          ),
          ModState.once => FilledButton(
            style: FilledButton.styleFrom(minimumSize: size, fixedSize: fixed, padding: pad),
            onPressed: _tap,
            onLongPress: longPress,
            child: marked(
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: c.onPrimary, shape: BoxShape.circle),
              ),
            ),
          ),
          ModState.locked => FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: size,
              fixedSize: fixed,
              padding: pad,
              side: BorderSide(color: c.onSurface, width: 3),
            ),
            onPressed: _tap,
            onLongPress: longPress,
            child: marked(Icon(Icons.lock_rounded, size: widget.compact ? 12 : 16)),
          ),
        };
        final locked = s == ModState.locked;
        return MergeSemantics(
          child: Semantics(
            label: modSpoken(widget.mod, widget.os),
            value: switch (s) {
              ModState.off => l.keyModOff,
              ModState.once => l.keyModOnce,
              ModState.locked => l.keyModLocked,
            },
            onLongPressHint: widget.longPressHint ?? (locked ? l.keyModUnlock : l.keyModLock),
            customSemanticsActions: {CustomSemanticsAction(label: locked ? l.keyModUnlock : l.keyModLock): _lock},
            child: button,
          ),
        );
      },
    );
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

/// 可捲動的一列（橫或直）：前後還有內容時兩端淡出，提示還有鍵。
class FadingScroll extends StatefulWidget {
  const FadingScroll({super.key, required this.children, this.axis = Axis.horizontal, this.padding = Space.s, this.gap});
  final List<Widget> children;
  final Axis axis;
  final double padding;

  /// 鍵之間的間距；null＝橫 8、直 4。
  final double? gap;

  @override
  State<FadingScroll> createState() => _FadingScrollState();
}

class _FadingScrollState extends State<FadingScroll> {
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
    final horizontal = widget.axis == Axis.horizontal;
    final children = [
      for (final w in widget.children)
        if (w is! SizedBox) w,
    ];
    final g = widget.gap ?? (horizontal ? Space.s : Space.xs);
    final gap = horizontal ? SizedBox(width: g) : SizedBox(height: g);
    final list = NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _update());
        return false;
      },
      child: SingleChildScrollView(
        controller: _sc,
        primary: false,
        scrollDirection: widget.axis,
        padding: horizontal ? EdgeInsets.symmetric(horizontal: widget.padding) : EdgeInsets.symmetric(vertical: widget.padding),
        child: Flex(
          direction: widget.axis,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, w) in children.indexed) ...[if (i > 0) gap, w],
          ],
        ),
      ),
    );
    if (!_start && !_end) return list;
    return ShaderMask(
      shaderCallback: (r) {
        final len = horizontal ? r.width : r.height;
        return LinearGradient(
          begin: horizontal ? Alignment.centerLeft : Alignment.topCenter,
          end: horizontal ? Alignment.centerRight : Alignment.bottomCenter,
          colors: [_start ? Colors.transparent : Colors.black, Colors.black, Colors.black, _end ? Colors.transparent : Colors.black],
          stops: [0, 24 / len, 1 - 24 / len, 1],
        ).createShader(r);
      },
      blendMode: BlendMode.dstIn,
      child: list,
    );
  }
}
