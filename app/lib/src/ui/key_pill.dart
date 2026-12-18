// SPDX-License-Identifier: AGPL-3.0-only
// 手機的底部控制（第三階段補充 §7，參考 Orca 手機 App PR #57369）：
// - KeyPill：一條 48dp 圓角工具列（直式在底部、橫式直的放在左側黑邊），⌨ 固定在最後。
// - Composer：按 ⌨ 才出現的一行打字框（保留中文組字，組完才送）。
// - showMoreKeys：⋯ 的底部面板（F1–F12、編輯鍵、PrtSc、Ctrl+Alt+Del、更多快捷鍵）。
// - DirectionPad：浮動方向盤，按住連發；每一下都送完整的按下和放開。
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../remote_input.dart';
import '../remote_keys.dart';
import 'key_bar.dart';
import 'tokens.dart';

/// 按一個鍵：帶上目前的修飾鍵，「用一次」的用完就清掉。
Future<void> sendKey(Modifiers m, String code, Future<void> Function(KeyCombo) onCombo) async {
  final combo = KeyCombo(code, m.active);
  m.consumeOnce();
  HapticFeedback.selectionClick();
  await onCombo(combo);
}

/// 鍵盤上的「倒 T」方向鍵小圖（上一顆、下排三顆）。Material 的十字箭頭看起來像「移動」（§9.2-G）。
class ArrowKeysIcon extends StatelessWidget {
  const ArrowKeysIcon({super.key});

  @override
  Widget build(BuildContext context) {
    final t = IconTheme.of(context);
    final s = t.size ?? 24;
    return SizedBox.square(dimension: s, child: CustomPaint(painter: _ArrowKeysPainter(t.color ?? Colors.white)));
  }
}

class _ArrowKeysPainter extends CustomPainter {
  _ArrowKeysPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 24;
    final key = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * u;
    final arrow = Paint()..color = color;
    const k = 6.6; // 一顆鍵的邊長（24 格裡）
    void cap(double x, double y, double turns) {
      final r = Rect.fromLTWH(x * u, y * u, k * u, k * u);
      canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(1.4 * u)), key);
      final c = r.center;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(turns * 3.14159265 * 2);
      canvas.drawPath(
        Path()
          ..moveTo(0, -1.6 * u)
          ..lineTo(1.6 * u, 0.9 * u)
          ..lineTo(-1.6 * u, 0.9 * u)
          ..close(),
        arrow,
      );
      canvas.restore();
    }

    const gap = 0.9;
    const row2 = 12 + gap / 2;
    const row1 = row2 - k - gap;
    const left = (24 - 3 * k - 2 * gap) / 2;
    cap(left + k + gap, row1, 0); // 上
    cap(left, row2, -0.25); // 左
    cap(left + k + gap, row2, 0.5); // 下
    cap(left + 2 * (k + gap), row2, 0.25); // 右
  }

  @override
  bool shouldRepaint(_ArrowKeysPainter old) => old.color != color;
}

/// pill 裡的文字鍵（Esc、Tab）。
class PillKey extends StatelessWidget {
  const PillKey({super.key, required this.label, required this.onPressed, this.compact = false});
  final String label;
  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Text(label);
    return TextButton(
      style: TextButton.styleFrom(
        minimumSize: const Size(Sizes.touchTarget, Sizes.touchTarget),
        fixedSize: const Size(Sizes.touchTarget, Sizes.touchTarget),
        padding: const EdgeInsets.symmetric(horizontal: Space.xs),
      ),
      onPressed: onPressed,
      child: FittedBox(fit: BoxFit.scaleDown, child: text),
    );
  }
}

class KeyPill extends StatelessWidget {
  const KeyPill({
    super.key,
    required this.axis,
    required this.os,
    required this.modifiers,
    required this.onCombo,
    required this.onShortcuts,
    required this.dpadOpen,
    required this.onDpad,
    required this.onKeyboard,
    required this.onMore,
    this.typing = false,
  });

  /// 打字框開著：⌨ 變成「收起鍵盤」（打字時畫面上只留這一顆鍵盤鈕，§9.2-B）。
  final bool typing;

  final Axis axis;
  final HostOs? os;
  final Modifiers modifiers;
  final Future<void> Function(KeyCombo) onCombo;
  final VoidCallback onShortcuts;
  final bool dpadOpen;
  final VoidCallback onDpad;
  final VoidCallback onKeyboard;
  final VoidCallback onMore;

  /// 橫的 pill 高度（同 Orca 48pt）、直的 pill 寬度（48 的鍵加兩邊 4）。
  static const barHeight = 48.0;
  static const railWidth = 56.0;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final c = Theme.of(context).colorScheme;
    final compact = axis == Axis.vertical;
    final items = <Widget>[
      // Shift 少用，放 ⋯ 面板的修飾鍵列（360 寬時要看得到 Ctrl 到 Tab，§7.3-A）。
      for (final m in const [Mod.ctrl, Mod.alt, Mod.meta])
        ModKey(
          mod: m,
          os: os,
          modifiers: modifiers,
          compact: true,
          onLongPress: m == Mod.ctrl || m == Mod.meta ? onShortcuts : null,
          longPressHint: m == Mod.ctrl || m == Mod.meta ? l.viewerShortcuts : null,
        ),
      PillKey(label: 'Esc', onPressed: () => sendKey(modifiers, 'Escape', onCombo)),
      PillKey(label: 'Tab', onPressed: () => sendKey(modifiers, 'Tab', onCombo)),
      Semantics(
        expanded: dpadOpen,
        child: IconButton(tooltip: l.keyDpad, isSelected: dpadOpen, onPressed: onDpad, icon: const ArrowKeysIcon()),
      ),
      IconButton(tooltip: l.keyMore, onPressed: onMore, icon: const Icon(Icons.more_horiz_rounded)),
    ];
    final keyboard = IconButton(
      tooltip: typing ? l.keyHideKeyboard : l.keyShowKeyboard,
      isSelected: typing,
      onPressed: onKeyboard,
      icon: const Icon(Icons.keyboard_rounded),
      selectedIcon: const Icon(Icons.keyboard_hide_rounded),
    );
    final divider = compact
        ? Divider(height: 1, indent: Space.s, endIndent: Space.s, color: c.outlineVariant)
        : VerticalDivider(width: 1, indent: Space.s, endIndent: Space.s, color: c.outlineVariant);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Semantics(
        container: true,
        label: l.keyBarLabel,
        explicitChildNodes: true,
        child: Material(
          color: c.surfaceContainerHigh,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: compact ? railWidth : null,
            height: compact ? null : barHeight,
            child: Flex(
              direction: axis,
              children: [
                Expanded(
                  child: FadingScroll(axis: axis, padding: 0, gap: 0, children: items),
                ),
                divider,
                keyboard,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 按 ⌨ 才出現的打字框：文字框、送出後按 Enter、送出、收起鍵盤。
class Composer extends StatefulWidget {
  const Composer({super.key, required this.onText, required this.onClose, this.modifiers, this.showClose = true});
  final Future<bool> Function(String text, {required bool enter}) onText;
  final VoidCallback onClose;

  /// 直式有 pill 的 ⌨ 可以收，這裡就不再放一顆（§9.2-B）；橫式 pill 收起時才放。
  final bool showClose;

  /// 修飾鍵開著時提醒：打字框送的是純文字，不套修飾鍵（補充 §5-1）。
  final Modifiers? modifiers;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  final _text = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// 送出：只送文字。↵：有字先送字、再按 Enter；沒字就只按 Enter（§9.2-D）。
  /// 取 controller 全文（含輸入法還在組字的部分），依序 await，Enter 不會比文字先到。
  Future<void> _send({bool enter = false}) async {
    if (_busy) return;
    final text = _text.text;
    if (text.isEmpty && !enter) return;
    _busy = true;
    try {
      final ok = await widget.onText(text, enter: enter);
      if (ok && text.isNotEmpty) _text.clear();
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final c = Theme.of(context).colorScheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Material(
        color: c.surfaceContainer,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.xs, vertical: Space.xs),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.modifiers != null)
                ListenableBuilder(
                  listenable: widget.modifiers!,
                  builder: (context, _) => widget.modifiers!.anyActive
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(Space.m, 0, Space.m, Space.xs),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(l.keyModHint, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant)),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              Row(
                children: [
                  if (widget.showClose)
                    IconButton(tooltip: l.keyHideKeyboard, onPressed: widget.onClose, icon: const Icon(Icons.keyboard_hide_rounded))
                  else
                    const SizedBox(width: Space.xs),
                  Expanded(
                    child: Semantics(
                      hint: l.keyTypeHelp,
                      child: TextField(
                        controller: _text,
                        autofocus: true,
                        minLines: 1,
                        maxLines: 3,
                        textInputAction: TextInputAction.send,
                        decoration: InputDecoration(isDense: true, hintText: l.keyTypeHint, hintMaxLines: 1),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                  ),
                  const SizedBox(width: Space.xs),
                  IconButton.outlined(tooltip: l.keyEnterKey, onPressed: () => _send(enter: true), icon: const Icon(Icons.keyboard_return_rounded)),
                  IconButton.filled(tooltip: l.keySendText, onPressed: _send, icon: const Icon(Icons.send_rounded)),
                  const SizedBox(width: Space.xs),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ⋯ 更多鍵：底部面板。上面一排修飾鍵（可以組 Alt+F4 之類），面板不自動關，方便連按。
Future<void> showMoreKeys(
  BuildContext context, {
  required HostOs? os,
  required Modifiers modifiers,
  required Future<void> Function(KeyCombo) onCombo,
  required VoidCallback onShortcuts,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) {
      final l = L10n.of(ctx);
      final t = Theme.of(ctx).textTheme;
      Widget k(String label, String code, {String? spoken, IconData? icon}) {
        if (!keyAvailable(KeyCombo(code), os)) return const SizedBox.shrink();
        final b = OutlinedButton(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(Sizes.touchTarget, Sizes.touchTarget),
            padding: const EdgeInsets.symmetric(horizontal: Space.m),
          ),
          onPressed: () => sendKey(modifiers, code, onCombo),
          child: spoken == null ? Text(label) : ExcludeSemantics(child: icon != null ? Icon(icon, size: 20) : Text(label)),
        );
        return spoken == null ? b : Semantics(label: spoken, child: b);
      }

      Widget section(String title, List<Widget> keys) {
        final shown = [
          for (final w in keys)
            if (w is! SizedBox) w,
        ];
        if (shown.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(title, style: t.titleSmall)),
              const SizedBox(height: Space.s),
              Wrap(spacing: Space.s, runSpacing: Space.s, children: shown),
            ],
          ),
        );
      }

      const cad = KeyCombo('Delete', [Mod.ctrl, Mod.alt]);
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(l.keyMore, style: t.titleLarge)),
              const SizedBox(height: Space.m),
              Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [for (final m in Mod.values) ModKey(mod: m, os: os, modifiers: modifiers)],
              ),
              const SizedBox(height: Space.l),
              section(l.keyFunctionKeys, [for (var i = 1; i <= 12; i++) k('F$i', 'F$i')]),
              section(l.keyNavKeys, [
                k('Home', 'Home'),
                k('End', 'End'),
                k('PgUp', 'PageUp'),
                k('PgDn', 'PageDown'),
                k('Del', 'Delete'),
                k('Ins', 'Insert'),
                k('', 'Backspace', spoken: l.keyBackspace, icon: Icons.backspace_outlined),
                k('Enter', 'Enter'),
              ]),
              section(l.keySystemKeys, [
                k('PrtSc', 'PrintScreen'),
                if (keyAvailable(cad, os))
                  HoldKey(
                    label: 'Ctrl+Alt+Del',
                    onSend: () async {
                      final messenger = ScaffoldMessenger.maybeOf(context);
                      await onCombo(cad);
                      messenger?.showSnackBar(SnackBar(content: Text(l.keyCadSent)));
                    },
                  ),
              ]),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.bolt_rounded),
                title: Text(l.keyMoreShortcuts),
                onTap: () {
                  Navigator.pop(ctx);
                  onShortcuts();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

enum PadCorner { topLeft, topRight, bottomLeft, bottomRight }

/// 浮動方向盤（3×3）：
///   ⌫  ↑  ✕
///   ←  ⏎  →
///   ✥  ↓  ⋯（位置）
/// 方向鍵與 ⌫ 按住連發（400ms 後每 60ms 一下）；放開、手指移出、關閉、[stopSignal] 通知（背景、旋轉）、dispose 都會停。
class DirectionPad extends StatefulWidget {
  const DirectionPad({super.key, required this.onKey, required this.onClose, required this.onDrag, required this.onPlace, required this.stopSignal});

  final void Function(String code) onKey;
  final VoidCallback onClose;
  final ValueChanged<Offset> onDrag;
  final ValueChanged<PadCorner> onPlace;

  /// 外面要求停止連發（App 進背景、旋轉）；直接聽通知，不等重建（背景時不會再畫下一格）。
  final Listenable stopSignal;

  static const cell = 48.0;
  static const size = cell * 3 + Space.xs * 2;
  static const repeatDelay = Duration(milliseconds: 400);
  static const repeatEvery = Duration(milliseconds: 60);

  @override
  State<DirectionPad> createState() => _DirectionPadState();
}

class _DirectionPadState extends State<DirectionPad> {
  Timer? _delay, _repeat;

  @override
  void initState() {
    super.initState();
    widget.stopSignal.addListener(_stop);
  }

  @override
  void didUpdateWidget(DirectionPad old) {
    super.didUpdateWidget(old);
    if (old.stopSignal != widget.stopSignal) {
      old.stopSignal.removeListener(_stop);
      widget.stopSignal.addListener(_stop);
    }
  }

  @override
  void dispose() {
    widget.stopSignal.removeListener(_stop);
    _stop();
    super.dispose();
  }

  void _start(String code) {
    _stop();
    widget.onKey(code);
    _delay = Timer(DirectionPad.repeatDelay, () {
      _repeat = Timer.periodic(DirectionPad.repeatEvery, (_) => widget.onKey(code));
    });
  }

  void _stop() {
    _delay?.cancel();
    _repeat?.cancel();
    _delay = _repeat = null;
  }

  Widget _repeatKey(String code, String spoken, Widget face) {
    final c = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: spoken,
      excludeSemantics: true,
      onTap: () => widget.onKey(code), // 報讀點兩下＝送一下
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _start(code),
        onTapUp: (_) => _stop(),
        onTapCancel: _stop, // 手指移出按鍵範圍
        child: Container(
          width: DirectionPad.cell,
          height: DirectionPad.cell,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.surfaceContainerHighest, borderRadius: BorderRadius.circular(Radii.chip)),
          child: IconTheme.merge(
            data: IconThemeData(color: c.onSurface),
            child: face,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final c = Theme.of(context).colorScheme;
    final drag = Semantics(
      label: l.keyDpadMove,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanUpdate: (d) => widget.onDrag(d.delta),
        child: const SizedBox.square(dimension: DirectionPad.cell, child: Icon(Icons.drag_indicator_rounded)),
      ),
    );
    final place = MenuAnchor(
      menuChildren: [
        for (final corner in PadCorner.values) MenuItemButton(onPressed: () => widget.onPlace(corner), child: Text(l.keyCorner(corner.name))),
      ],
      builder: (context, controller, _) => IconButton(
        tooltip: l.keyDpadPosition,
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.more_horiz_rounded),
      ),
    );
    return Semantics(
      container: true,
      label: l.keyDpad,
      explicitChildNodes: true,
      child: Material(
        color: c.surfaceContainerHigh.withValues(alpha: 0.94),
        elevation: 3,
        borderRadius: BorderRadius.circular(Radii.list),
        child: Padding(
          padding: const EdgeInsets.all(Space.xs),
          child: SizedBox.square(
            dimension: DirectionPad.cell * 3,
            child: GridView.count(
              crossAxisCount: 3,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                _repeatKey('Backspace', l.keyBackspace, const Icon(Icons.backspace_outlined, size: 20)),
                _repeatKey('ArrowUp', l.keyArrowUp, const Icon(Icons.keyboard_arrow_up_rounded)),
                IconButton(tooltip: l.keyDpadClose, onPressed: widget.onClose, icon: const Icon(Icons.close_rounded)),
                _repeatKey('ArrowLeft', l.keyArrowLeft, const Icon(Icons.keyboard_arrow_left_rounded)),
                Semantics(
                  button: true,
                  label: 'Enter',
                  excludeSemantics: true,
                  onTap: () => widget.onKey('Enter'),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => widget.onKey('Enter'), // Enter 不連發
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: c.primaryContainer, borderRadius: BorderRadius.circular(Radii.chip)),
                      child: Icon(Icons.keyboard_return_rounded, color: c.onPrimaryContainer),
                    ),
                  ),
                ),
                _repeatKey('ArrowRight', l.keyArrowRight, const Icon(Icons.keyboard_arrow_right_rounded)),
                drag,
                _repeatKey('ArrowDown', l.keyArrowDown, const Icon(Icons.keyboard_arrow_down_rounded)),
                place,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
