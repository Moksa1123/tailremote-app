// SPDX-License-Identifier: AGPL-3.0-only
// 連線畫面的外殼（介面規劃書 §3.6、第三階段補充 §1、§5）：不管遠端畫面是 WebView 還是測試用的假畫面。
// - 直式（高 > 寬）：最上方一條常駐的實體工具列，不疊在遠端畫面上。
// - 橫式與寬螢幕：收成把手，預設右側、垂直置中（TailRemote 自己的控制在上方中間、下方中間與兩個下角）。
//   把手可上下拖，也可在「更多 › 把手位置」選（拖曳的替代方式）；點一下展開工具列，再點或按 Esc 收起。
// - 自動收起（5 秒）只在：沒開報讀、沒接實體鍵盤、焦點不在工具列內。收起時焦點回把手。
// - App 進背景、關閉畫面、重新整理之前，送一次四個修飾鍵放開，避免遠端卡鍵（§5-2）。
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../remote_input.dart';
import '../remote_keys.dart';
import 'app_theme.dart';
import 'key_bar.dart';
import 'tokens.dart';

enum HandleSide { left, right }

enum HandlePlace { top, center, bottom }

/// 「更多」選單裡由外部提供的項目（例如全螢幕、畫面方向、改用瀏覽器開）。
class ViewerMenuItem {
  const ViewerMenuItem(this.icon, this.label, this.onPressed, {this.children});
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final List<ViewerMenuItem>? children;
}

class ViewerShell extends StatefulWidget {
  const ViewerShell({
    super.key,
    required this.name,
    required this.remote,
    required this.input,
    required this.os,
    required this.onEnd,
    required this.onReload,
    required this.onShortcuts,
    this.overlays = const [],
    this.menuItems = const [],
    this.showKeysInitially = false,
    this.hasHardwareKeyboard = false,
    this.onHandleRect,
    this.autoHide = const Duration(seconds: 5),
  });

  final String name;
  final Widget remote;
  final RemoteInput input;
  final HostOs? os;
  final VoidCallback onEnd;
  final Future<void> Function() onReload;
  final VoidCallback onShortcuts;
  final List<Widget> overlays;
  final List<ViewerMenuItem> menuItems;
  final bool showKeysInitially;

  /// 接了實體鍵盤（Mac 一律視為有）：不自動收起工具列。
  final bool hasHardwareKeyboard;

  /// 把手在畫面上的位置（邏輯像素）；Android 用來設定返回手勢排除區。null＝沒有把手。
  final ValueChanged<Rect?>? onHandleRect;
  final Duration autoHide;

  @override
  State<ViewerShell> createState() => ViewerShellState();
}

class ViewerShellState extends State<ViewerShell> with WidgetsBindingObserver {
  final modifiers = Modifiers();
  final _handleFocus = FocusNode(debugLabel: 'handle');
  final _toolbarScope = FocusScopeNode(debugLabel: 'toolbar');
  final _handleKey = GlobalKey();
  // 鍵盤列直式、橫式各記各的：直式照 showKeysInitially，橫式預設收起（橫式高度太少，毒舌第三階段必修 2）。
  late bool _keysPortrait = widget.showKeysInitially;
  bool _keysLandscape = false;
  bool _portrait = true;
  bool get _showKeys => _portrait ? _keysPortrait : _keysLandscape;
  set _showKeys(bool v) => _portrait ? _keysPortrait = v : _keysLandscape = v;
  bool _toolbarOpen = false;
  HandleSide _side = HandleSide.right;
  double _y = 0.5; // 把手中心在可用高度的比例
  Timer? _hideTimer;
  Rect? _lastRect;

  bool get showKeys => _showKeys;
  bool get toolbarOpen => _toolbarOpen;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    releaseKeys(); // 保險：正常路徑在 _end／背景時就放過了；這裡 WebView 可能已拆掉，送不到也無妨。
    _hideTimer?.cancel();
    _handleFocus.dispose();
    _toolbarScope.dispose();
    modifiers.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) releaseKeys();
  }

  /// 四個修飾鍵放開（不管當下有沒有按著，送了也無害）。
  Future<void> releaseKeys() async {
    await widget.input.keys(releaseAllMods).catchError((_) => false);
  }

  Future<void> sendCombo(KeyCombo c) => widget.input.keys(strokesFor(c));

  Future<bool> _sendText(String text, {required bool enter}) async {
    if (text.isNotEmpty && !await widget.input.text(text)) return false;
    if (enter) await sendCombo(const KeyCombo('Enter'));
    return true;
  }

  Future<void> _reload() async {
    await releaseKeys();
    await widget.onReload();
  }

  /// 先等放鍵送出（最多 300ms）再結束，免得頁面關掉、WebView 先拆掉，放鍵沒送到。
  Future<void> _end() async {
    await releaseKeys().timeout(const Duration(milliseconds: 300), onTimeout: () {});
    if (mounted) widget.onEnd();
  }

  void toggleKeys() => setState(() => _showKeys = !_showKeys);

  // ---------- 把手與工具列 ----------

  void _openToolbar() {
    setState(() => _toolbarOpen = true);
    // 用鍵盤打開時把焦點移進工具列。
    if (FocusManager.instance.highlightMode == FocusHighlightMode.traditional) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _toolbarScope.nextFocus());
    }
    _armHide();
  }

  void _closeToolbar() {
    final hadFocus = _toolbarScope.hasFocus;
    _hideTimer?.cancel();
    setState(() => _toolbarOpen = false);
    if (hadFocus) WidgetsBinding.instance.addPostFrameCallback((_) => _handleFocus.requestFocus());
  }

  void _armHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(widget.autoHide, () {
      if (!mounted || !_toolbarOpen) return;
      final keyboard = widget.hasHardwareKeyboard || FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
      if (MediaQuery.accessibleNavigationOf(context) || keyboard || _toolbarScope.hasFocus) return;
      _closeToolbar();
    });
  }

  void _placeHandle(HandleSide side, HandlePlace place) => setState(() {
    _side = side;
    _y = switch (place) {
      HandlePlace.top => 0.2,
      HandlePlace.center => 0.5,
      HandlePlace.bottom => 0.8,
    };
  });

  void _reportHandle(bool visible) {
    if (widget.onHandleRect == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Rect? r;
      final box = _handleKey.currentContext?.findRenderObject() as RenderBox?;
      if (visible && box != null && box.hasSize) r = box.localToGlobal(Offset.zero) & box.size;
      if (r != _lastRect) {
        _lastRect = r;
        widget.onHandleRect!(r);
      }
    });
  }

  // ---------- 畫面 ----------

  List<Widget> _buttons(BuildContext context, {required bool labels, required bool handleMode}) {
    final l = L10n.of(context);
    Widget b(IconData icon, String label, VoidCallback onPressed, {bool selected = false}) => labels
        ? TextButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label), style: selected ? _selectedStyle(context) : null)
        : IconButton(tooltip: label, onPressed: onPressed, icon: Icon(icon), isSelected: selected);
    // 「結束連線」最危險，一律有文字（毒舌第三階段必修 1）。
    final end = TextButton.icon(onPressed: _end, icon: const Icon(Icons.close_rounded), label: Text(l.viewerEnd));
    return [
      end,
      b(Icons.keyboard_rounded, l.viewerKeyboard, toggleKeys, selected: _showKeys),
      b(Icons.bolt_rounded, l.viewerShortcuts, widget.onShortcuts),
      b(Icons.refresh_rounded, l.viewerReload, _reload),
      _moreMenu(context, labels: labels, handleMode: handleMode),
    ];
  }

  ButtonStyle _selectedStyle(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return TextButton.styleFrom(backgroundColor: c.secondaryContainer, foregroundColor: c.onSecondaryContainer);
  }

  Widget _moreMenu(BuildContext context, {required bool labels, required bool handleMode}) {
    final l = L10n.of(context);
    Widget item(ViewerMenuItem m) => m.children == null
        ? MenuItemButton(leadingIcon: Icon(m.icon), onPressed: m.onPressed, child: Text(m.label))
        : SubmenuButton(leadingIcon: Icon(m.icon), menuChildren: [for (final c in m.children!) item(c)], child: Text(m.label));
    return MenuAnchor(
      menuChildren: [
        if (handleMode)
          SubmenuButton(
            leadingIcon: const Icon(Icons.drag_indicator_rounded),
            menuChildren: [
              for (final side in HandleSide.values)
                for (final place in HandlePlace.values)
                  MenuItemButton(onPressed: () => _placeHandle(side, place), child: Text(l.viewerHandleSide(side.name, place.name))),
            ],
            child: Text(l.viewerHandlePosition),
          ),
        for (final m in widget.menuItems) item(m),
      ],
      builder: (context, controller, _) {
        void toggle() => controller.isOpen ? controller.close() : controller.open();
        return labels
            ? TextButton.icon(onPressed: toggle, icon: const Icon(Icons.more_horiz_rounded), label: Text(l.viewerMore))
            : IconButton(tooltip: l.viewerMore, onPressed: toggle, icon: const Icon(Icons.more_horiz_rounded));
      },
    );
  }

  Widget _portraitBar(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final w = MediaQuery.sizeOf(context).width;
    return Material(
      color: c.surfaceContainer,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: _buttons(context, labels: w >= 600, handleMode: false),
          ),
        ),
      ),
    );
  }

  Widget _handleLayer(BuildContext context, BoxConstraints box) {
    final l = L10n.of(context);
    final c = Theme.of(context).colorScheme;
    final mq = MediaQuery.of(context);
    final gestures = mq.systemGestureInsets;
    final inset =
        (_side == HandleSide.right ? gestures.right : gestures.left).clamp(Space.l, 64.0) +
        (_side == HandleSide.right ? mq.viewPadding.right : mq.viewPadding.left);
    const hh = 64.0;
    final top = (box.maxHeight * _y - hh / 2).clamp(Space.s, box.maxHeight - hh - Space.s);
    final right = _side == HandleSide.right;

    final handle = Semantics(
      button: true,
      expanded: _toolbarOpen,
      label: _toolbarOpen ? l.viewerHideToolbar : l.viewerShowToolbar,
      excludeSemantics: true,
      onTap: () => _toolbarOpen ? _closeToolbar() : _openToolbar(),
      child: Focus(
        focusNode: _handleFocus,
        onKeyEvent: (_, e) {
          if (e is KeyDownEvent && (e.logicalKey == LogicalKeyboardKey.enter || e.logicalKey == LogicalKeyboardKey.space)) {
            _toolbarOpen ? _closeToolbar() : _openToolbar();
            return KeyEventResult.handled;
          }
          return KeyEventResult.ignored;
        },
        child: _HandleBody(
          key: _handleKey,
          focusNode: _handleFocus,
          open: _toolbarOpen,
          pointsLeft: right,
          onTap: () => _toolbarOpen ? _closeToolbar() : _openToolbar(),
          onDrag: (dy) => setState(() => _y = ((_y * box.maxHeight + dy) / box.maxHeight).clamp(0.1, 0.9)),
        ),
      ),
    );

    final toolbar = FocusScope(
      node: _toolbarScope,
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): _closeToolbar},
        child: Listener(
          onPointerDown: (_) => _armHide(),
          child: Material(
            color: c.surfaceContainerHigh,
            elevation: 3,
            borderRadius: BorderRadius.circular(Radii.sheet),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: Row(mainAxisSize: MainAxisSize.min, children: _buttons(context, labels: false, handleMode: true)),
            ),
          ),
        ),
      ),
    );

    _reportHandle(true);
    return Stack(
      children: [
        Positioned(
          top: top,
          left: right ? null : inset,
          right: right ? inset : null,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (right && _toolbarOpen) ...[toolbar, const SizedBox(width: Space.s)],
              handle,
              if (!right && _toolbarOpen) ...[const SizedBox(width: Space.s), toolbar],
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    final size = MediaQuery.sizeOf(context);
    final portrait = size.height > size.width;
    _portrait = portrait;
    if (portrait) _reportHandle(false);

    final remote = Semantics(label: l.viewerRemoteLabel(widget.name), child: widget.remote);
    final body = Column(
      children: [
        if (portrait) _portraitBar(context),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => Stack(
              children: [
                Positioned.fill(child: remote),
                ...widget.overlays,
                if (!portrait) Positioned.fill(child: _handleLayer(context, box)),
              ],
            ),
          ),
        ),
        if (_showKeys) KeyBar(os: widget.os, modifiers: modifiers, onCombo: sendCombo, onText: _sendText),
      ],
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_toolbarOpen) {
          _closeToolbar();
        } else if (_showKeys) {
          setState(() => _showKeys = false);
        } else {
          _end();
        }
      },
      child: Scaffold(backgroundColor: Colors.black, resizeToAvoidBottomInset: true, body: body),
    );
  }
}

/// 把手本體：48×64，半透明深色底＋2dp 淺色外框，白底、黑底、照片上都看得到（規劃書必改 3）。
class _HandleBody extends StatefulWidget {
  const _HandleBody({super.key, required this.focusNode, required this.open, required this.pointsLeft, required this.onTap, required this.onDrag});
  final FocusNode focusNode;
  final bool open, pointsLeft;
  final VoidCallback onTap;
  final ValueChanged<double> onDrag;

  @override
  State<_HandleBody> createState() => _HandleBodyState();
}

class _HandleBodyState extends State<_HandleBody> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocus);
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    super.dispose();
  }

  void _onFocus() => setState(() => _focused = widget.focusNode.hasFocus);

  @override
  Widget build(BuildContext context) {
    // 收合時箭頭指向畫面內（展開方向），展開時指向邊緣（收起方向）；不用 ✕，免得跟「結束連線」混淆。
    final inward = widget.pointsLeft ? Icons.chevron_left_rounded : Icons.chevron_right_rounded;
    final outward = widget.pointsLeft ? Icons.chevron_right_rounded : Icons.chevron_left_rounded;
    final icon = widget.open ? outward : inward;
    return FocusRing(
      focused: _focused,
      radius: 14,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onVerticalDragUpdate: (d) => widget.onDrag(d.delta.dy),
        child: Container(
          width: Sizes.touchTarget,
          height: 64,
          decoration: BoxDecoration(
            color: const Color(0xCC1F1F1F),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xE6FFFFFF), width: 2),
          ),
          child: Icon(icon, color: Colors.white),
        ),
      ),
    );
  }
}
