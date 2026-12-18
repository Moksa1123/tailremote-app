// SPDX-License-Identifier: AGPL-3.0-only
// 連線畫面的外殼（介面規劃書 §3.6、第三階段補充 §1、§5）：不管遠端畫面是 WebView 還是測試用的假畫面。
// - 直式（高 > 寬）：最上方一條常駐的實體工具列，不疊在遠端畫面上。
// - 橫式與寬螢幕：收成把手，預設右側、垂直置中（TailRemote 自己的控制在上方中間、下方中間與兩個下角）。
//   把手可上下拖，也可在「更多 › 把手位置」選（拖曳的替代方式）；點一下展開工具列，再點或按 Esc 收起。
// - 自動收起（5 秒）只在：沒開報讀、沒接實體鍵盤、焦點不在工具列內。收起時焦點回把手。
// - App 進背景、關閉畫面、重新整理之前，送一次四個修飾鍵放開，避免遠端卡鍵（§5-2）。
// - 鍵盤（第三階段補充 §7，參考 Orca）：手機用 48dp pill；直式在底部，橫式直的放在左側黑邊
//   （內縮避開返回手勢區與鏡頭挖孔，放不下才退回底部）。按 ⌨ 才出現打字框；橫式打字時只留打字框那一行。
//   平板（isPhone 為假）維持原本的鍵盤列。
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../mouse_settings.dart';
import '../remote_input.dart';
import '../remote_keys.dart';
import '../unlock.dart';
import 'app_theme.dart';
import 'key_bar.dart';
import 'key_pill.dart';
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
    this.mouseSettings,
  });

  /// 「滑鼠與觸控」設定；null＝全 App 共用那一份（測試可換）。
  final MouseSettings? mouseSettings;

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
  // 鍵盤列直式、橫式各記各的。直式照 showKeysInitially；橫式：手機的直 pill 不佔高度，所以也照 showKeysInitially，
  // 平板橫式的大鍵盤列太高，預設收起（毒舌第三階段必修 2）。
  bool? _keysPortrait; // null＝使用者沒切過，跟著 showKeysInitially（實體鍵盤是非同步偵測到的，要能跟上）
  bool? _keysLandscape;
  bool _portrait = true, _phone = true;
  bool get _showKeys => _portrait ? (_keysPortrait ?? widget.showKeysInitially) : (_keysLandscape ?? (_phone && widget.showKeysInitially));
  set _showKeys(bool v) => _portrait ? _keysPortrait = v : _keysLandscape = v;

  /// 按了 ⌨：打字框出現。系統鍵盤被收掉（例如按返回）時跟著收。
  bool _typing = false, _sawInset = false;

  /// 浮動方向盤：開關、直式／橫式各自的位置（左上角，在遠端區域內的座標；null＝預設位置）。
  bool _dpad = false;
  final Map<bool, Offset?> _padPos = {true: null, false: null};

  /// 加一＝要求方向盤停止連發（進背景、旋轉）。
  /// 背景時不會再畫下一格，所以不能靠重建停止，要直接通知（測試抓到的坑）。
  final _stopRepeat = ValueNotifier<int>(0);

  /// 拿不到遠端畫面實際比例時假設 16:9（Mac 常見 16:10 黑邊更寬，所以偏保守）。
  static const assumedRemoteAspect = 16 / 9;
  bool _toolbarOpen = false;
  HandleSide _side = HandleSide.right;
  double? _y; // 把手中心在可用高度的比例；null＝預設（右側有滑鼠盤時靠上，否則置中）
  Timer? _hideTimer;
  Rect? _lastRect;

  /// 手機的滑鼠盤（貼邊長方形）目前的位置；null＝不改（原樣、平板）。
  DockPlacement? _dock;
  String? _sentCss;
  ({bool pan, bool tap, bool hint})? _sentConfig;

  MouseSettings get _mouse => widget.mouseSettings ?? MouseSettings.instance;

  bool get showKeys => _showKeys;
  bool get toolbarOpen => _toolbarOpen;
  bool get typing => _typing;
  bool get dpadOpen => _dpad;
  DockPlacement? get dock => _dock;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _mouse.addListener(_onMouse);
  }

  void _onMouse() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _mouse.removeListener(_onMouse);
    releaseKeys(); // 保險：正常路徑在 _end／背景時就放過了；這裡 WebView 可能已拆掉，送不到也無妨。
    _hideTimer?.cancel();
    _handleFocus.dispose();
    _toolbarScope.dispose();
    modifiers.dispose();
    _stopRepeat.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 送密碼中只要離開前景（含拉下通知列）就停。
    if (state != AppLifecycleState.resumed) _abortUnlock = true;
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      releaseKeys();
      _stopRepeat.value++;
    }
  }

  /// 四個修飾鍵放開（不管當下有沒有按著，送了也無害），並收掉進行中的雙指平移。
  Future<void> releaseKeys() async {
    await widget.input.releaseGesture().catchError((_) => false);
    await widget.input.keys(releaseAllMods).catchError((_) => false);
  }

  /// 手機用貼邊長方形時，滑鼠盤放哪：直式底部中間橫排；橫式右側直排（跟把手同一條邊線）。
  /// 高度不夠（例如橫式打字時）改放底部橫排。
  DockPlacement? _dockFor(MediaQueryData mq, Size box) {
    if (!_phone || _mouse.dock != MouseDockStyle.side) return null;
    final large = _mouse.size == MouseDockSize.large;
    final bottomInset = _stageReachesBottom ? mq.viewPadding.bottom : 0.0;
    final flat = DockPlacement(vertical: false, right: 0, bottom: Space.s + bottomInset, large: large);
    if (_portrait) return flat;
    final right = mq.systemGestureInsets.right.clamp(Space.l, 64.0) + mq.viewPadding.right;
    final side = DockPlacement(vertical: true, right: right, bottom: Space.s + bottomInset, large: large);
    return side.extent.$2 + Space.s * 2 <= box.height ? side : flat;
  }

  /// 浮動提示（SnackBar）的邊距：避開滑鼠盤（底部橫排就墊高，右側直排就讓出右邊）。
  EdgeInsets snackMargin() {
    const base = EdgeInsets.all(Space.l);
    final d = _dock;
    final box = _stageKey.currentContext?.findRenderObject() as RenderBox?;
    if (d == null || box == null || !box.hasSize) return base;
    final screenH = MediaQuery.sizeOf(context).height;
    final belowStage = screenH - box.localToGlobal(Offset(0, box.size.height)).dy;
    return d.vertical
        ? base.copyWith(right: d.right + d.extent.$1 + Space.s)
        : base.copyWith(bottom: belowStage + d.bottom + d.extent.$2 + Space.s);
  }

  final _stageKey = GlobalKey();

  /// 遠端畫面是不是一路延伸到螢幕底（下方沒有 pill／打字框）。
  bool get _stageReachesBottom => !_typing && !(_portrait ? _showKeys : (_showKeys && !_landscapeRail));
  bool _landscapeRail = true;

  /// 把樣式和觸控設定送進 WebView（有變才送）。
  void _syncWeb() {
    if (!mounted) return;
    final l = L10n.of(context);
    final css = viewerCss(dock: _dock, cursorScale: cursorScale(_mouse.cursor), leftLabel: l.mouseLeft, rightLabel: l.mouseRight);
    if (css != _sentCss) {
      _sentCss = css;
      widget.input.style(css);
    }
    final cfg = (pan: _mouse.twoFingerPan, tap: _mouse.tapAtFinger, hint: _mouse.zoomHintShown);
    if (cfg != _sentConfig) {
      _sentConfig = cfg;
      widget.input.config(
        pan: cfg.pan,
        tapAtFinger: cfg.tap,
        zoomHintShown: cfg.hint,
        aria: {'left': l.mouseLeftAria, 'wheel': l.mouseWheelAria, 'right': l.mouseRightAria},
      );
    }
  }

  Future<void> sendCombo(KeyCombo c) => widget.input.keys(strokesFor(c));

  /// 正在送密碼（§9.6-2）：擋住畫面觸控與打字，免得手指的操作插在密碼按鍵中間。
  bool _unlocking = false, _abortUnlock = false;
  bool get unlocking => _unlocking;

  /// 逐鍵送密碼，最後按 Enter。每個字元送之前都問 [stillValid]（網址還是這台電腦、bridge 還在）；
  /// 進背景、換頁、斷線就停下。不管怎麼結束都放開所有修飾鍵（含 Shift）。回傳 true＝全部送完。
  Future<bool> typePassword(String pw, {required Future<bool> Function() stillValid, Duration gap = const Duration(milliseconds: 30)}) async {
    if (_unlocking) return false;
    if (_typing) _closeTyping();
    setState(() {
      _unlocking = true;
      _abortUnlock = false;
    });
    try {
      Future<bool> go() async => !_abortUnlock && mounted && await stillValid();
      for (final ch in pw.split('')) {
        if (!await go()) return false;
        if (!await widget.input.keys(charStrokes(ch))) return false;
        await Future<void>.delayed(gap);
      }
      if (!await go()) return false;
      return await widget.input.keys(strokesFor(const KeyCombo('Enter')));
    } catch (_) {
      return false;
    } finally {
      await releaseKeys();
      if (mounted) setState(() => _unlocking = false);
    }
  }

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

  void toggleDpad() => setState(() {
    _dpad = !_dpad;
    _stopRepeat.value++;
  });

  void _openTyping() => setState(() {
    _typing = true;
    _sawInset = false;
  });

  void _closeTyping() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _typing = false);
  }

  void _more() => showMoreKeys(context, os: widget.os, modifiers: modifiers, onCombo: sendCombo, onShortcuts: widget.onShortcuts);

  Offset _defaultPad(Size box, bool portrait) {
    const s = DirectionPad.size;
    final d = _dock;
    if (portrait) {
      // 直式：遠端畫面（假設 16:9、上下置中）下方的黑邊，靠右；避開 TailRemote 下方中間的滑鼠鍵。
      final videoH = box.width / assumedRemoteAspect;
      var y = (box.height + videoH) / 2 + Space.s;
      if (d != null && !d.vertical) y = math.min(y, box.height - d.bottom - d.extent.$2 - Space.s - s); // 放在滑鼠盤上面
      return Offset(box.width - s - Space.s, y);
    }
    // 橫式：右下（把手在右側中間，不重疊）；右側黑邊給了直排滑鼠盤，就放左下、靠近 pill，少蓋遠端畫面右下角。
    final x = d != null && d.vertical ? Space.s : box.width - s - Space.s;
    final y = d != null && !d.vertical ? box.height - d.bottom - d.extent.$2 - Space.s - s : box.height - s - Space.s;
    return Offset(x, y);
  }

  Offset _clampPad(Offset o, Size box) {
    const s = DirectionPad.size;
    return Offset(o.dx.clamp(0.0, math.max(0.0, box.width - s)), o.dy.clamp(0.0, math.max(0.0, box.height - s)));
  }

  Offset _corner(PadCorner c, Size box) {
    const s = DirectionPad.size, m = Space.s;
    return switch (c) {
      PadCorner.topLeft => const Offset(m, m),
      PadCorner.topRight => Offset(box.width - s - m, m),
      PadCorner.bottomLeft => Offset(m, box.height - s - m),
      PadCorner.bottomRight => Offset(box.width - s - m, box.height - s - m),
    };
  }

  Widget _padLayer(Size box) {
    final p = _portrait;
    final pos = _clampPad(_padPos[p] ?? _defaultPad(box, p), box);
    return Positioned(
      left: pos.dx,
      top: pos.dy,
      child: DirectionPad(
        stopSignal: _stopRepeat,
        onKey: (code) => sendKey(modifiers, code, sendCombo),
        onClose: toggleDpad,
        onDrag: (d) => setState(() => _padPos[p] = _clampPad(pos + d, box)),
        onPlace: (c) => setState(() => _padPos[p] = _corner(c, box)),
      ),
    );
  }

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
    final right = _side == HandleSide.right;
    // 右側有直排滑鼠盤：把手預設靠上，而且不往下蓋到滑鼠盤。
    final d = _dock;
    final dockTop = right && d != null && d.vertical ? box.maxHeight - d.bottom - d.extent.$2 : null;
    final y = _y ?? (dockTop != null ? 0.2 : 0.5);
    final maxTop = math.max(Space.s, (dockTop ?? box.maxHeight) - hh - Space.s);
    final top = (box.maxHeight * y - hh / 2).clamp(Space.s, maxTop);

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
          onDrag: (dy) => setState(() => _y = ((top + hh / 2 + dy) / box.maxHeight).clamp(0.1, 0.9)),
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
    final mq = MediaQuery.of(context);
    final size = mq.size;
    final portrait = size.height > size.width;
    if (portrait != _portrait) {
      _stopRepeat.value++; // 旋轉：方向盤停止連發
      widget.input.releaseGesture().catchError((_) => false); // 旋轉：收掉進行中的雙指平移
    }
    _portrait = portrait;
    _phone = isPhoneSize(size);
    if (portrait) _reportHandle(false);

    // 系統鍵盤被收掉（返回鍵）時，打字框跟著收。
    if (_typing) {
      if (mq.viewInsets.bottom > 0) {
        _sawInset = true;
      } else if (_sawInset) {
        _sawInset = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _typing) setState(() => _typing = false);
        });
      }
    }

    final remote = Semantics(label: l.viewerRemoteLabel(widget.name), child: widget.remote);
    final stage = LayoutBuilder(
      builder: (context, box) {
        _dock = _dockFor(mq, box.biggest);
        WidgetsBinding.instance.addPostFrameCallback((_) => _syncWeb());
        return Stack(
          key: _stageKey,
          children: [
            Positioned.fill(child: remote),
            ...widget.overlays,
            if (!portrait) Positioned.fill(child: _handleLayer(context, box)),
            if (_phone && _dpad) _padLayer(box.biggest),
          ],
        );
      },
    );

    Widget pill(Axis axis) => KeyPill(
      axis: axis,
      os: widget.os,
      modifiers: modifiers,
      onCombo: sendCombo,
      onShortcuts: widget.onShortcuts,
      dpadOpen: _dpad,
      onDpad: toggleDpad,
      onKeyboard: _typing ? _closeTyping : _openTyping,
      onMore: _more,
      typing: _typing,
    );
    Widget bottomPill() => Padding(
      padding: EdgeInsets.fromLTRB(
        Space.xs + mq.viewPadding.left,
        Space.xs,
        Space.xs + mq.viewPadding.right,
        Space.xs + (_typing ? 0 : mq.viewPadding.bottom),
      ),
      child: pill(Axis.horizontal),
    );
    // 直式有 pill 的 ⌨ 可以收，打字框就不放收起鈕（§9.2-B）。
    final composer = Composer(onText: _sendText, onClose: _closeTyping, modifiers: modifiers, showClose: !(portrait && _showKeys));

    final Widget body;
    if (!_phone) {
      body = Column(
        children: [
          if (portrait) _portraitBar(context),
          Expanded(child: stage),
          if (_showKeys) KeyBar(os: widget.os, modifiers: modifiers, onCombo: sendCombo, onText: _sendText, onShortcuts: widget.onShortcuts),
        ],
      );
    } else if (portrait) {
      body = Column(
        children: [
          // 打字時收起頂列，把高度還給遠端畫面（§9.2-A）；收鍵盤後回來。
          if (_typing) SizedBox(height: mq.viewPadding.top) else _portraitBar(context),
          Expanded(child: stage),
          if (_typing) composer,
          if (_showKeys) bottomPill(),
        ],
      );
    } else if (_typing) {
      // 橫式打字：畫面只剩鍵盤上方一點，pill 先收起，只留打字框那一行（§7.5-3）。
      body = Column(
        children: [
          Expanded(child: stage),
          SafeArea(top: false, bottom: false, child: composer),
        ],
      );
    } else if (_showKeys) {
      // 直的 pill 放左側黑邊，內縮避開返回手勢區與鏡頭挖孔（§7.5-2）。
      final inset = math.max(mq.systemGestureInsets.left, mq.viewPadding.left);
      final fits = (size.width - KeyPill.railWidth - inset - Space.s) / size.height >= assumedRemoteAspect;
      _landscapeRail = fits;
      body = fits
          ? Row(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(inset + Space.xs, Space.xs + mq.viewPadding.top, Space.xs, Space.xs + mq.viewPadding.bottom),
                  child: pill(Axis.vertical),
                ),
                Expanded(child: stage),
              ],
            )
          : Column(
              children: [
                Expanded(child: stage),
                bottomPill(),
              ],
            );
    } else {
      body = stage;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_toolbarOpen) {
          _closeToolbar();
        } else if (_typing) {
          _closeTyping();
        } else if (_dpad) {
          toggleDpad();
        } else if (_showKeys) {
          setState(() => _showKeys = false);
        } else {
          _end();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        resizeToAvoidBottomInset: true,
        // 樹的結構固定（只切換 absorbing），送密碼前後 WebView 不會被重建。
        body: Stack(
          fit: StackFit.expand,
          children: [
            AbsorbPointer(absorbing: _unlocking, child: ExcludeFocus(excluding: _unlocking, child: body)),
            if (_unlocking) ...[
              const ModalBarrier(dismissible: false, color: Color(0x59000000)),
              Center(
                child: Semantics(
                  liveRegion: true,
                  child: Chip(
                    avatar: const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    label: Text(l.unlockTyping),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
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
