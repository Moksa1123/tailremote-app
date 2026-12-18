// SPDX-License-Identifier: AGPL-3.0-only
// 「滑鼠與觸控」設定：全 App 共用（第一期；每台電腦各存留到第二期）。改了馬上生效，連線畫面聽 notifyListeners。
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 滑鼠鍵（TailRemote 檢視器的左鍵、滾輪、右鍵）放哪裡。
enum MouseDockStyle {
  /// 手機：橫式放右側黑邊直排、直式放底部橫排，長方形、不擋遠端畫面（預設）。
  side,

  /// TailRemote 原本的半圓形浮動滑鼠。
  original,
}

enum MouseDockSize { normal, large }

enum CursorSize { normal, large, xlarge }

class MouseSettings extends ChangeNotifier {
  /// 正式版用 [instance]；測試可以自己建一份。
  MouseSettings();
  static final instance = MouseSettings();

  static const _kDock = 'remogate.mouse.dock', _kSize = 'remogate.mouse.size', _kCursor = 'remogate.mouse.cursor';
  static const _kPan = 'remogate.mouse.twoFingerPan', _kHint = 'remogate.mouse.zoomHintShown';
  static const _kTap = 'remogate.mouse.tapAtFinger';

  MouseDockStyle dock = MouseDockStyle.side;
  MouseDockSize size = MouseDockSize.normal;
  CursorSize cursor = CursorSize.normal;

  /// 放大後雙指平行拖曳＝移動畫面（沒放大時雙指照舊是捲動）。
  bool twoFingerPan = true;

  /// 點一下＝游標先跳到手指的位置再按（拖曳移動游標照舊是觸控板）。關掉＝照 TailRemote 原本，按在游標目前的位置。
  bool tapAtFinger = true;

  /// 第一次放大的提示看過了沒（只顯示一次）。
  bool zoomHintShown = false;

  bool get isDefault =>
      dock == MouseDockStyle.side && size == MouseDockSize.normal && cursor == CursorSize.normal && twoFingerPan && tapAtFinger;

  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final p = await SharedPreferences.getInstance();
      dock = _pick(MouseDockStyle.values, p.getString(_kDock), dock);
      size = _pick(MouseDockSize.values, p.getString(_kSize), size);
      cursor = _pick(CursorSize.values, p.getString(_kCursor), cursor);
      twoFingerPan = p.getBool(_kPan) ?? twoFingerPan;
      tapAtFinger = p.getBool(_kTap) ?? tapAtFinger;
      zoomHintShown = p.getBool(_kHint) ?? zoomHintShown;
      notifyListeners();
    } catch (_) {
      // 讀不到就用預設值。
    }
  }

  static T _pick<T extends Enum>(List<T> values, String? name, T fallback) =>
      values.where((v) => v.name == name).firstOrNull ?? fallback;

  Future<void> _save() async {
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_kDock, dock.name);
      await p.setString(_kSize, size.name);
      await p.setString(_kCursor, cursor.name);
      await p.setBool(_kPan, twoFingerPan);
      await p.setBool(_kTap, tapAtFinger);
      await p.setBool(_kHint, zoomHintShown);
    } catch (_) {}
  }

  void setDock(MouseDockStyle v) {
    dock = v;
    _save();
  }

  void setSize(MouseDockSize v) {
    size = v;
    _save();
  }

  void setCursor(CursorSize v) {
    cursor = v;
    _save();
  }

  void setTwoFingerPan(bool v) {
    twoFingerPan = v;
    _save();
  }

  void setTapAtFinger(bool v) {
    tapAtFinger = v;
    _save();
  }

  void markZoomHintShown() {
    zoomHintShown = true;
    _save();
  }

  /// 恢復預設（提示看過與否不動）。
  void reset() {
    dock = MouseDockStyle.side;
    size = MouseDockSize.normal;
    cursor = CursorSize.normal;
    twoFingerPan = true;
    tapAtFinger = true;
    _save();
  }

  @visibleForTesting
  void debugReset() {
    dock = MouseDockStyle.side;
    size = MouseDockSize.normal;
    cursor = CursorSize.normal;
    twoFingerPan = true;
    tapAtFinger = true;
    zoomHintShown = false;
    _loaded = false;
  }
}

/// 游標放大倍率（乘在 TailRemote 自己的縮放上；它沒放大時約 10px）。
double cursorScale(CursorSize c) => switch (c) {
      CursorSize.normal => 1,
      CursorSize.large => 1.6,
      CursorSize.xlarge => 2.2,
    };
