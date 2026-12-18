// SPDX-License-Identifier: AGPL-3.0-only
// 電腦清單的一列（§3.2、§3.3）：最少 72dp、通用圖示、名稱、狀態；右側「⋯」更多動作。
// 寬螢幕：點一下＝選取（左側 4dp 色條＋底色＋selected 語意），雙擊或 Enter＝連線，右鍵＝選單。
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart' show PointerDeviceKind, kDoubleTapTimeout;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../hosts.dart';
import '../probe.dart';
import 'app_theme.dart';
import 'status.dart';
import 'tokens.dart';

/// 一鍵解鎖：Android（Keystore）與 iPhone（鑰匙圈）。
final bool unlockAvailable = !kIsWeb && (Platform.isAndroid || Platform.isIOS);

enum ComputerAction { connect, diagnose, qr, rename, delete, password }

/// 通用圖示，不用商標 logo（§2.3）。
IconData computerIcon(String? platform) => switch ((platform ?? '').toLowerCase()) {
      'macos' || 'mac' || 'darwin' => Icons.laptop_rounded,
      'windows' => Icons.desktop_windows_rounded,
      'linux' || 'omarchy' => Icons.terminal_rounded,
      _ => Icons.computer_rounded,
    };

class ComputerRow extends StatefulWidget {
  const ComputerRow({
    super.key,
    required this.entry,
    required this.report,
    required this.status,
    required this.onTap,
    required this.onAction,
    this.selected = false,
    this.selectable = false,
    this.onConnect,
    this.onFocus,
    this.focusNode,
  });

  final HostEntry entry;
  final ProbeReport? report;
  final HostStatus status;

  /// 手機：依狀態連線或看原因；寬螢幕：選取。
  final VoidCallback onTap;
  final void Function(ComputerAction) onAction;

  /// 寬螢幕的選取模式。
  final bool selectable;
  final bool selected;

  /// 寬螢幕：雙擊或 Enter 連線。
  final VoidCallback? onConnect;

  /// 寬螢幕：方向鍵把焦點移到這列時＝選取。
  final VoidCallback? onFocus;
  final FocusNode? focusNode;

  @override
  State<ComputerRow> createState() => _ComputerRowState();
}

class _ComputerRowState extends State<ComputerRow> {
  final _menu = MenuController();
  late final FocusNode _focus = widget.focusNode ?? FocusNode();
  bool _focused = false;
  DateTime? _lastTap;
  PointerDeviceKind? _tapKind;

  @override
  void dispose() {
    if (widget.focusNode == null) _focus.dispose();
    super.dispose();
  }

  // 不同時用 onTap 和 onDoubleTap（會讓單擊延遲 300ms）；自己判斷第二下。
  // 雙擊連線只給滑鼠：觸控平板點兩下太容易誤觸，觸控用「⋯」或詳細頁的連線按鈕。
  void _handleTap() {
    // 寬螢幕：點了就把焦點放在這列，接著按 Enter 就能連線（§3.3）。
    if (widget.selectable) _focus.requestFocus();
    final mouse = _tapKind == PointerDeviceKind.mouse;
    _tapKind = null;
    final now = DateTime.now();
    final second = mouse && _lastTap != null && now.difference(_lastTap!) < kDoubleTapTimeout;
    _lastTap = second || !mouse ? null : now;
    if (second && widget.selectable && widget.onConnect != null) {
      widget.onConnect!();
    } else {
      widget.onTap();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    final e = widget.entry;
    final statusText = widget.status.label(l, widget.report);
    final hint = widget.selectable
        ? null
        : widget.status == HostStatus.unreachable
            ? l.actionSeeReason
            : l.actionConnect;

    final menuItems = <(ComputerAction, IconData, String)>[
      if (widget.status.canConnect) (ComputerAction.connect, Icons.play_arrow_rounded, l.actionConnect),
      (ComputerAction.diagnose, Icons.troubleshoot_rounded, l.actionDiagnose),
      (ComputerAction.qr, Icons.qr_code_2_rounded, l.actionQr),
      (ComputerAction.rename, Icons.edit_rounded, l.actionRename),
      // 登入密碼（一鍵解鎖，只限 Android）：放清單 ⋯，不用先進「診斷」才找得到。
      if (unlockAvailable) (ComputerAction.password, Icons.key_rounded, l.unlockSettingsTitle),
      (ComputerAction.delete, Icons.delete_outline_rounded, l.actionDelete),
    ];

    // 報讀：整列念成一句「名稱，狀態」，點兩下的提示依情況是「連線」或「看原因」（§3.2）。
    // 子元件的語意整個排除，所以點擊與長按動作要掛在這一層。
    final content = Semantics(
      container: true,
      button: true,
      selected: widget.selectable ? widget.selected : null,
      label: l.listSemantics(e.name, statusText),
      onTap: _handleTap,
      onTapHint: hint,
      onLongPress: () => _menu.open(),
      onLongPressHint: l.actionMore,
      excludeSemantics: true,
      child: InkWell(
            focusNode: _focus,
            borderRadius: BorderRadius.circular(Radii.list),
            onTapDown: (d) => _tapKind = d.kind,
            onTap: _handleTap,
            onSecondaryTapDown: (d) => _menu.open(position: d.localPosition),
            onLongPress: () => _menu.open(),
            onFocusChange: (f) {
              setState(() => _focused = f);
              if (f) widget.onFocus?.call();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: Sizes.listRowMin),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(Space.l, Space.m, Space.xs, Space.m),
                child: Row(children: [
                  ExcludeSemantics(child: Icon(computerIcon(widget.report?.summary?.platform), color: c.onSurfaceVariant)),
                  const SizedBox(width: Space.l),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(e.name, style: t.titleMedium),
                      const SizedBox(height: 2),
                      HostStatusLine(status: widget.status, report: widget.report),
                    ]),
                  ),
                  const SizedBox(width: Sizes.touchTarget), // 給右側「⋯」按鈕留位置
                ]),
              ),
            ),
          ),
    );

    // Enter 只綁在列本身：焦點在「⋯」或它的選單時，Enter 要照常按那個按鈕或選項，不能變成連線。
    final rowContent = widget.selectable && widget.onConnect != null
        ? CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.enter): widget.onConnect!,
              const SingleActivator(LogicalKeyboardKey.numpadEnter): widget.onConnect!,
            },
            child: content,
          )
        : content;

    final menuButton = MenuAnchor(
      controller: _menu,
      menuChildren: [
        for (final (a, icon, label) in menuItems)
          MenuItemButton(
            leadingIcon: Icon(icon),
            onPressed: () => widget.onAction(a),
            child: Text(label),
          ),
      ],
      builder: (context, controller, _) => IconButton(
        tooltip: l.moreActionsFor(e.name),
        icon: const Icon(Icons.more_horiz_rounded),
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );

    final selectedBg = widget.selectable && widget.selected;
    final row = Material(
      color: selectedBg ? c.secondaryContainer : c.surfaceContainerLow,
      borderRadius: BorderRadius.circular(Radii.list),
      child: Stack(children: [
        rowContent,
        // 選取指示：左側 4dp 色條（不只靠底色，§3.3）。
        if (selectedBg)
          PositionedDirectional(
            start: 0,
            top: Space.m,
            bottom: Space.m,
            child: ExcludeSemantics(
              child: Container(
                width: 4,
                decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(2)),
              ),
            ),
          ),
        PositionedDirectional(end: Space.xs, top: 0, bottom: 0, child: Center(child: menuButton)),
      ]),
    );

    return FocusRing(focused: _focused, child: row);
  }
}
