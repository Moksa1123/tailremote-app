// SPDX-License-Identifier: AGPL-3.0-only
// 從 App 原生介面把按鍵、快捷鍵、文字送進 TailRemote 檢視器。
//
// 做法：在 WebView 裡的主機頁面注入一小段 JS（window.__remogate），
// 對 TailRemote 的 #stage 元素派送 KeyboardEvent（它用 event.code 判斷實體鍵位，不檢查 isTrusted），
// 文字則寫進它的 #softKeyboard 欄位再派送 input 事件，走它原本的「文字輸入」路徑（支援中文）。
// 這依賴 TailRemote 檢視器的 DOM（2.1.0／2.2.0 驗證過）；找不到元素時 JS 回傳 false，App 會提示。
import 'dart:convert';

import 'remote_keys.dart';

enum Mod { ctrl, alt, shift, meta }

/// 一個按鍵組合，例如 Ctrl+Shift+Esc。code 是 DOM KeyboardEvent.code。
class KeyCombo {
  const KeyCombo(this.code, [this.mods = const []]);
  final String code;
  final List<Mod> mods;
}

class Shortcut {
  const Shortcut(this.label, this.combo, {this.icon});
  final String label;
  final KeyCombo combo;
  final String? icon;
}

/// 主機作業系統。決定 Ctrl 還是 ⌘、Win 鍵叫什麼。
enum HostOs { windows, macos, linux }

HostOs hostOsFrom(String? platform) => hostOsTryFrom(platform) ?? HostOs.windows;

/// 不知道就回 null（鍵盤列用來決定要不要顯示 Ctrl+Alt+Del 等鍵）。
HostOs? hostOsTryFrom(String? platform) => switch ((platform ?? '').toLowerCase()) {
      'macos' || 'mac' || 'darwin' => HostOs.macos,
      'linux' || 'omarchy' => HostOs.linux,
      'windows' || 'win32' || 'win' => HostOs.windows,
      _ => null,
    };

String modLabel(Mod m, HostOs os) => switch (m) {
      Mod.ctrl => os == HostOs.macos ? '⌃ Ctrl' : 'Ctrl',
      Mod.alt => os == HostOs.macos ? '⌥ Option' : 'Alt',
      Mod.shift => os == HostOs.macos ? '⇧ Shift' : 'Shift',
      Mod.meta => switch (os) { HostOs.macos => '⌘ Cmd', HostOs.windows => '⊞ Win', HostOs.linux => 'Super' },
    };

/// 常用快捷鍵，依主機作業系統。
List<Shortcut> shortcutsFor(HostOs os) {
  final cmd = os == HostOs.macos ? Mod.meta : Mod.ctrl; // 「主要」修飾鍵
  final common = <Shortcut>[
    Shortcut('複製', KeyCombo('KeyC', [cmd])),
    Shortcut('剪下', KeyCombo('KeyX', [cmd])),
    Shortcut('貼上', KeyCombo('KeyV', [cmd])),
    Shortcut('復原', KeyCombo('KeyZ', [cmd])),
    Shortcut('重做', os == HostOs.macos ? const KeyCombo('KeyZ', [Mod.meta, Mod.shift]) : const KeyCombo('KeyY', [Mod.ctrl])),
    Shortcut('全選', KeyCombo('KeyA', [cmd])),
    Shortcut('儲存', KeyCombo('KeyS', [cmd])),
    Shortcut('尋找', KeyCombo('KeyF', [cmd])),
    Shortcut('新分頁', KeyCombo('KeyT', [cmd])),
    Shortcut('關分頁', KeyCombo('KeyW', [cmd])),
    Shortcut('重新整理', KeyCombo('KeyR', [cmd])),
  ];
  return switch (os) {
    HostOs.macos => [
        ...common,
        const Shortcut('切換 App', KeyCombo('Tab', [Mod.meta])),
        const Shortcut('Spotlight', KeyCombo('Space', [Mod.meta])),
        const Shortcut('結束 App', KeyCombo('KeyQ', [Mod.meta])),
        const Shortcut('強制結束', KeyCombo('Escape', [Mod.meta, Mod.alt])),
        const Shortcut('截圖（選取）', KeyCombo('Digit4', [Mod.meta, Mod.shift])),
        const Shortcut('任務控制', KeyCombo('ArrowUp', [Mod.ctrl])),
        const Shortcut('切換輸入法', KeyCombo('Space', [Mod.ctrl])),
        const Shortcut('鎖定螢幕', KeyCombo('KeyQ', [Mod.ctrl, Mod.meta])),
      ],
    HostOs.windows => [
        ...common,
        const Shortcut('切換視窗', KeyCombo('Tab', [Mod.alt])),
        const Shortcut('開始選單', KeyCombo('MetaLeft')),
        const Shortcut('顯示桌面', KeyCombo('KeyD', [Mod.meta])),
        const Shortcut('檔案總管', KeyCombo('KeyE', [Mod.meta])),
        const Shortcut('關閉視窗', KeyCombo('F4', [Mod.alt])),
        const Shortcut('工作管理員', KeyCombo('Escape', [Mod.ctrl, Mod.shift])),
        const Shortcut('Ctrl+Alt+Del', KeyCombo('Delete', [Mod.ctrl, Mod.alt])),
        const Shortcut('截圖（選取）', KeyCombo('KeyS', [Mod.meta, Mod.shift])),
        const Shortcut('切換輸入法', KeyCombo('Space', [Mod.meta])),
        const Shortcut('鎖定電腦', KeyCombo('KeyL', [Mod.meta])),
      ],
    HostOs.linux => [
        ...common,
        const Shortcut('切換視窗', KeyCombo('Tab', [Mod.alt])),
        const Shortcut('啟動器', KeyCombo('Space', [Mod.meta])),
        const Shortcut('關閉視窗', KeyCombo('KeyW', [Mod.meta])),
      ],
  };
}

/// 媒體鍵（三種主機都支援）。
const List<Shortcut> mediaShortcuts = [
  Shortcut('音量 −', KeyCombo('AudioVolumeDown')),
  Shortcut('音量 +', KeyCombo('AudioVolumeUp')),
  Shortcut('靜音', KeyCombo('AudioVolumeMute')),
  Shortcut('播放／暫停', KeyCombo('MediaPlayPause')),
];

// ---------- 巨集 ----------
// 一行一個動作：
//   Ctrl+Shift+T      按鍵組合（修飾鍵：Ctrl、Alt/Option、Shift、Win/Cmd/Meta/Super）
//   text: 你好        打一段文字
//   wait: 500         等 500 毫秒（上限 10 秒）
//   # 註解            略過

sealed class MacroStep {
  const MacroStep();
}

class ComboStep extends MacroStep {
  const ComboStep(this.combo);
  final KeyCombo combo;
}

class TextStep extends MacroStep {
  const TextStep(this.text);
  final String text;
}

class WaitStep extends MacroStep {
  const WaitStep(this.ms);
  final int ms;
}

class Macro {
  const Macro(this.name, this.script);
  final String name;
  final String script;

  Map<String, String> toJson() => {'name': name, 'script': script};
  static Macro? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = '${raw['name'] ?? ''}'.trim();
    final script = '${raw['script'] ?? ''}';
    if (name.isEmpty || parseMacro(script).error != null) return null;
    return Macro(name.length > 30 ? name.substring(0, 30) : name, script);
  }
}

const _modNames = {
  'ctrl': Mod.ctrl, 'control': Mod.ctrl, '⌃': Mod.ctrl,
  'alt': Mod.alt, 'option': Mod.alt, 'opt': Mod.alt, '⌥': Mod.alt,
  'shift': Mod.shift, '⇧': Mod.shift,
  'win': Mod.meta, 'cmd': Mod.meta, 'command': Mod.meta, 'meta': Mod.meta, 'super': Mod.meta, '⌘': Mod.meta,
};

const _keyNames = {
  'esc': 'Escape', 'escape': 'Escape', 'tab': 'Tab', 'enter': 'Enter', 'return': 'Enter', 'space': 'Space',
  'backspace': 'Backspace', 'delete': 'Delete', 'del': 'Delete', 'insert': 'Insert', 'ins': 'Insert',
  'home': 'Home', 'end': 'End', 'pageup': 'PageUp', 'pgup': 'PageUp', 'pagedown': 'PageDown', 'pgdn': 'PageDown',
  'up': 'ArrowUp', 'down': 'ArrowDown', 'left': 'ArrowLeft', 'right': 'ArrowRight',
  '↑': 'ArrowUp', '↓': 'ArrowDown', '←': 'ArrowLeft', '→': 'ArrowRight',
  'printscreen': 'PrintScreen', 'prtsc': 'PrintScreen',
  'volumeup': 'AudioVolumeUp', 'volumedown': 'AudioVolumeDown', 'mute': 'AudioVolumeMute', 'playpause': 'MediaPlayPause',
  '-': 'Minus', '=': 'Equal', ',': 'Comma', '.': 'Period', '/': 'Slash', ';': 'Semicolon', "'": 'Quote',
  '[': 'BracketLeft', ']': 'BracketRight', '\\': 'Backslash', '`': 'Backquote',
};

/// 解析「Ctrl+Shift+T」這種寫法。單獨的修飾鍵（例如 Win）也可以。
KeyCombo? parseCombo(String text) {
  final parts = text.split('+').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
  if (text.trim().endsWith('++')) parts.add('+'); // 不支援「+」本身
  if (parts.isEmpty) return null;
  final mods = <Mod>[];
  for (final p in parts.take(parts.length - 1)) {
    final m = _modNames[p.toLowerCase()];
    if (m == null || mods.contains(m)) return null;
    mods.add(m);
  }
  final last = parts.last;
  final lower = last.toLowerCase();
  String? code;
  if (RegExp(r'^[a-z]$', caseSensitive: false).hasMatch(last)) {
    code = 'Key${last.toUpperCase()}';
  } else if (RegExp(r'^\d$').hasMatch(last)) {
    code = 'Digit$last';
  } else if (RegExp(r'^f([1-9]|1[0-9]|2[0-4])$', caseSensitive: false).hasMatch(last)) {
    code = last.toUpperCase();
  } else if (_keyNames.containsKey(lower)) {
    code = _keyNames[lower];
  } else if (_modNames.containsKey(lower) && mods.isEmpty) {
    code = const {Mod.ctrl: 'ControlLeft', Mod.alt: 'AltLeft', Mod.shift: 'ShiftLeft', Mod.meta: 'MetaLeft'}[_modNames[lower]];
  } else if (!_modNames.containsKey(lower) && RegExp(r'^[A-Z][A-Za-z0-9]+$').hasMatch(last)) {
    code = last; // 直接寫 DOM code，例如 NumpadEnter
  }
  if (code == null) return null;
  return KeyCombo(code, mods);
}

class MacroParse {
  const MacroParse(this.steps, [this.error]);
  final List<MacroStep> steps;
  final String? error;
}

MacroParse parseMacro(String script) {
  final steps = <MacroStep>[];
  final lines = script.split(RegExp(r'\r?\n'));
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i].trim();
    if (line.isEmpty || line.startsWith('#')) continue;
    final lower = line.toLowerCase();
    if (lower.startsWith('text:')) {
      final t = line.substring(5).trimLeft();
      if (t.isEmpty) return MacroParse(const [], '第 ${i + 1} 行：text: 後面沒有文字');
      steps.add(TextStep(t));
    } else if (lower.startsWith('wait:')) {
      final ms = int.tryParse(line.substring(5).trim());
      if (ms == null || ms < 0 || ms > 10000) return MacroParse(const [], '第 ${i + 1} 行：wait 要是 0–10000 毫秒');
      steps.add(WaitStep(ms));
    } else {
      final c = parseCombo(line);
      if (c == null) return MacroParse(const [], '第 ${i + 1} 行：看不懂「$line」');
      steps.add(ComboStep(c));
    }
  }
  if (steps.isEmpty) return const MacroParse([], '巨集是空的');
  if (steps.length > 100) return const MacroParse([], '巨集最多 100 個動作');
  return MacroParse(steps);
}

/// 範例巨集（第一次使用時預設放進清單）。
const List<Macro> sampleMacros = [
  Macro('開記事本（Windows）', 'Win+R\nwait: 400\ntext: notepad\nEnter'),
  Macro('開終端機（Mac）', 'Cmd+Space\nwait: 400\ntext: Terminal\nwait: 300\nEnter'),
  Macro('複製並貼到下一欄', 'Ctrl+C\nTab\nCtrl+V'),
];

/// 從主機頁面（同源）讀 /api/status 的 platform，透過 RemoGatePlatform channel 回傳給 App。
const String platformJs = r'''
fetch('/api/status', {credentials: 'same-origin'})
  .then(function (r) { return r.json(); })
  .then(function (d) { if (window.RemoGatePlatform) RemoGatePlatform.postMessage(String(d.platform || '')); })
  .catch(function () {});
''';

/// 擷取遠端畫面：把 TailRemote 的 <video> 目前的畫格畫到 canvas，回傳 PNG 的 base64（沒有畫面回空字串）。
const String captureJs = r'''
(function () {
  var v = document.querySelector('#stage video') || document.querySelector('video');
  if (!v || !v.videoWidth) return '';
  var c = document.createElement('canvas');
  c.width = v.videoWidth; c.height = v.videoHeight;
  c.getContext('2d').drawImage(v, 0, 0);
  return c.toDataURL('image/png').split(',')[1] || '';
})();
''';

const List<String> functionKeys = ['F1', 'F2', 'F3', 'F4', 'F5', 'F6', 'F7', 'F8', 'F9', 'F10', 'F11', 'F12'];

String textJsCall(String text) => 'window.__remogate?window.__remogate.text(${jsonEncode(text)}):false';

String keysJsCall(List<KeyStroke> strokes) =>
    'window.__remogate?window.__remogate.keys(${jsonEncode([for (final s in strokes) s.toJson()])}):false';

String styleJsCall(String? css) => 'window.__remogate?window.__remogate.style(${jsonEncode(css ?? '')}):false';

/// 手機上滑鼠盤（#mouseDock：左鍵、滾輪、右鍵）固定成長方形的位置。
/// right／bottom 是離 WebView 邊緣的距離（CSS px；TailRemote 頁面是 width=device-width，等於 dp）。
class DockPlacement {
  const DockPlacement({required this.vertical, required this.right, required this.bottom, this.large = false});

  /// 真＝橫式放右側直排；假＝直式放底部中間橫排。
  final bool vertical;
  final double right, bottom;
  final bool large;

  double get _key => large ? 56 : 48; // 按鍵短邊（≥48dp）
  double get _keyLong => vertical ? _key : (large ? 84 : 72);
  double get _wheelLong => vertical ? (large ? 104 : 88) : _key;
  static const _pad = 4.0, _gap = 4.0;

  /// 滑鼠盤佔的寬高（外殼用來避開把手、方向盤）。
  (double, double) get extent => vertical
      ? (_key + _pad * 2, _key * 2 + _wheelLong + _gap * 2 + _pad * 2)
      : (_keyLong * 2 + _key + _gap * 2 + _pad * 2, _key + _pad * 2);

  @override
  bool operator ==(Object other) =>
      other is DockPlacement && other.vertical == vertical && other.right == right && other.bottom == bottom && other.large == large;

  @override
  int get hashCode => Object.hash(vertical, right, bottom, large);
}

/// 給 TailRemote 檢視器的樣式。手指按的仍是檢視器自己的按鈕（按住拖曳、中鍵、拖開停住連續捲動都照它原本的行為），
/// App 只改外觀、位置與游標大小，只認 DOM id。dock 為 null＝滑鼠盤維持原樣；什麼都沒改回 null（不注入）。
String? viewerCss({DockPlacement? dock, double cursorScale = 1, String leftLabel = 'L', String rightLabel = 'R'}) {
  final b = StringBuffer();
  if (cursorScale != 1) {
    b.writeln('#touchCursor svg{scale:${cursorScale.toStringAsFixed(2)}!important}');
    b.writeln('#touchCursor.pressed svg{scale:${(cursorScale * .86).toStringAsFixed(2)}!important}');
  }
  if (dock != null) {
    String px(double v) => '${v.toStringAsFixed(1)}px';
    final place = dock.vertical
        ? 'left:auto!important;right:${px(dock.right)}!important;flex-direction:column!important;transform:none!important;'
        : 'left:50%!important;right:auto!important;flex-direction:row!important;transform:translateX(-50%)!important;';
    final k = px(dock._key);
    b.write('''
#dockKeyboard{display:none!important}
#mouseDock{position:fixed!important;top:auto!important;bottom:${px(dock.bottom)}!important;${place}width:auto!important;height:auto!important;display:flex!important;align-items:center!important;gap:4px!important;padding:4px!important;border-radius:16px!important;background:rgba(24,24,28,.86)!important;transition:opacity .2s ease!important}
#mouseDock[hidden]{display:none!important}
#mouseDock:before{display:none!important}
#mouseDock .mouseKey{width:${px(dock._keyLong)}!important;height:$k!important;flex:none!important;clip-path:none!important;border-radius:12px!important;background:rgba(255,255,255,.12)!important;color:#fff!important;font:600 14px/$k system-ui,sans-serif!important;text-align:center!important}
#mouseDock .mouseKey .mouseKeyArt{display:none!important}
#mouseDock .mouseLeft::after{content:${jsonEncode(leftLabel)}}
#mouseDock .mouseRight::after{content:${jsonEncode(rightLabel)}}
#mouseDock .mouseKey.held,#mouseDock .mouseKey[aria-pressed=true]{background:#fff!important;color:#000!important}
#mouseDock .mouseWheel{width:$k!important;height:${px(dock._wheelLong)}!important;margin:0!important;flex:none!important;border-radius:12px!important;background:rgba(255,255,255,.12)!important;border:1.5px solid rgba(255,255,255,.72)!important;box-shadow:none!important}
#mouseDock .mouseWheel .wheelRidges{display:block!important;opacity:1!important;inset:6px 10px!important;background-image:repeating-linear-gradient(to bottom,rgba(255,255,255,.85) 0px,rgba(255,255,255,.85) 2px,transparent 2px,transparent 7px)!important}
#mouseDock .mouseWheel.held,#mouseDock .mouseWheel.scrolling{background:rgba(255,255,255,.35)!important;border-color:#fff!important}
#mouseDock.dock-hidden{opacity:0!important;pointer-events:none!important}
''');
  }
  return b.isEmpty ? null : b.toString();
}

/// aria：報讀用的中文名稱，key 是 left／wheel／right（檢視器原本是英文）。
String configJsCall({required bool pan, bool tapAtFinger = true, required bool zoomHintShown, Map<String, String> aria = const {}}) =>
    'window.__remogate?window.__remogate.config(${jsonEncode({'pan': pan, 'tap': tapAtFinger, 'zoomHintShown': zoomHintShown, 'aria': aria})}):false';

const String releaseGestureJsCall = 'window.__remogate?window.__remogate.releaseGesture():false';

/// 送進遠端的介面。正式版是 WebView（WebRemoteInput），測試用假的記錄送了什麼。
abstract class RemoteInput {
  Future<bool> keys(List<KeyStroke> strokes);

  /// 純文字（走 TailRemote 的文字輸入路徑，可用中文），不套用修飾鍵（第三階段補充 §5-1）。
  Future<bool> text(String text);

  /// 注入 App 樣式；null＝移除（回到檢視器原樣）。
  Future<bool> style(String? css);

  /// 觸控設定：放大後雙指平移開關、縮放提示看過沒、滑鼠鍵的報讀名稱。
  Future<bool> config({required bool pan, bool tapAtFinger = true, required bool zoomHintShown, Map<String, String> aria = const {}});

  /// 收掉進行中的合成手勢（進背景、轉向、結束連線），檢視器不會以為還有手指按著。
  Future<bool> releaseGesture();
}

/// 注入到主機頁面的 helper。重複注入沒關係（已存在就跳過）。
const String bridgeJs = r'''
(function () {
  if (window.__remogate) return true;
  function keyFor(code) {
    if (/^Key[A-Z]$/.test(code)) return code.slice(3).toLowerCase();
    if (/^Digit\d$/.test(code)) return code.slice(5);
    if (code === 'Space') return ' ';
    if (/^(Control|Alt|Shift|Meta)(Left|Right)$/.test(code)) return code.replace(/(Left|Right)$/, '');
    return code;
  }
  function stage() { return document.getElementById('stage'); }
  function send(type, code, m) {
    var t = stage();
    if (!t) return false;
    if (document.activeElement !== t && t.focus) t.focus({ preventScroll: true });
    t.dispatchEvent(new KeyboardEvent(type, {
      code: code, key: keyFor(code), bubbles: true, cancelable: true,
      ctrlKey: !!m.ctrl, altKey: !!m.alt, shiftKey: !!m.shift, metaKey: !!m.meta
    }));
    return true;
  }
  // 事件清單由 App 端的純函式產生（remote_keys.dart）：[1 按下／0 放開, code, ctrl, alt, shift, meta]。
  function keys(list) {
    if (!stage()) return false;
    for (var i = 0; i < list.length; i++) {
      var k = list[i];
      send(k[0] ? 'keydown' : 'keyup', k[1], { ctrl: k[2], alt: k[3], shift: k[4], meta: k[5] });
    }
    return true;
  }
  function text(s) {
    var f = document.getElementById('softKeyboard');
    if (!f) return false;
    f.value = s;
    f.dispatchEvent(new InputEvent('input', { inputType: 'insertText', data: s, bubbles: true }));
    return true;
  }
  // 注入／移除 App 的樣式（目前用來把檢視器的滑鼠盤固定成側邊長方形）。只認 DOM id，不碰檢視器內部函式。
  // 回傳 false＝檢視器沒有滑鼠盤（版本不同），App 不提示、照原樣。
  function style(css) {
    var s = document.getElementById('remogate-style');
    if (!css) { if (s) s.remove(); return true; }
    if (!document.getElementById('mouseDock') || !document.getElementById('mouseWheel')) { if (s) s.remove(); return false; }
    if (!s) { s = document.createElement('style'); s.id = 'remogate-style'; document.head.appendChild(s); }
    s.textContent = css;
    return true;
  }
  // ---- 點一下：游標先跳到手指的位置 ----
  // 檢視器的觸控板模式：點一下按在「游標目前的位置」，要先拖曳把游標移過去（北鼻：找游標很麻煩）。
  // 做法：單指或雙指點一下（沒移動、480ms 內放開＝跟檢視器的長按門檻一樣）時，在檢視器處理 touchend 之前送一個合成 mousemove
  // 到手指的位置，檢視器自己的 mousemove 會把游標移過去，接著它原本的 touchend 就在新位置按左鍵（雙指＝右鍵）。拖曳、長按、按鈕都不碰。
  // 不跳的情況（毒舌 7.5 必改）：
  // - 點在游標附近（40px 內）：照舊按在游標上，先拖曳對準小目標再點的用法不被打掉。
  // - 連點：上一下 500ms 內、離上一下 24px 內，沿用同一個位置，遠端才認得成雙擊。
  var tapCfg = { on: true };
  var tap = null, lastTap = null;
  var TAP_MS = 480, NEAR_CURSOR = 40, DOUBLE_MS = 500, DOUBLE_PX = 24;
  // 檢視器畫的觸控游標（#touchCursor，transform: translate3d(x, y) 相對於它的容器）在螢幕上的位置；沒顯示就回 null。
  function cursorAt() {
    var c = document.getElementById('touchCursor');
    if (!c || c.hidden) return null;
    var m = /translate3d\(\s*([-\d.]+)px\s*,\s*([-\d.]+)px/.exec(c.style.transform || '');
    if (!m) return null;
    var box = c.offsetParent || c.parentElement;
    var r = box ? box.getBoundingClientRect() : { left: 0, top: 0 };
    return { x: r.left + parseFloat(m[1]), y: r.top + parseFloat(m[2]) };
  }
  function onControl(e) {
    var el = e.target;
    return !!(el && el.closest && el.closest('button,[role="slider"],[role="button"],input,textarea,#mouseDock'));
  }
  window.addEventListener('touchstart', function (e) {
    if (faking || !inStage(e)) return;
    if (!tap) tap = { t: Date.now(), starts: {}, max: 0, moved: false, control: false };
    for (var i = 0; i < e.changedTouches.length; i++) {
      var p = e.changedTouches[i];
      tap.starts[p.identifier] = { x: p.clientX, y: p.clientY };
    }
    tap.max = Math.max(tap.max, e.touches.length);
    if (onControl(e)) tap.control = true;
  }, { capture: true, passive: true });
  window.addEventListener('touchmove', function (e) {
    if (faking || !tap || tap.moved) return;
    for (var i = 0; i < e.changedTouches.length; i++) {
      var p = e.changedTouches[i], s = tap.starts[p.identifier];
      if (s && Math.hypot(p.clientX - s.x, p.clientY - s.y) > 10) { tap.moved = true; return; }
    }
  }, { capture: true, passive: true });
  function tapEnd(e) {
    if (faking || !tap || e.touches.length) return;
    var t = tap;
    tap = null;
    var now = Date.now();
    if (e.type !== 'touchend' || !tapCfg.on || t.moved || t.control || t.max > 2 || now - t.t > TAP_MS) return;
    var x = 0, y = 0, n = 0;
    for (var k in t.starts) { x += t.starts[k].x; y += t.starts[k].y; n++; }
    var s = stage();
    if (!n || !s) return;
    x /= n; y /= n;
    var prev = lastTap;
    lastTap = { x: x, y: y, t: now };
    if (prev && now - prev.t < DOUBLE_MS && Math.hypot(x - prev.x, y - prev.y) < DOUBLE_PX) return;
    var cur = cursorAt();
    if (cur && Math.hypot(x - cur.x, y - cur.y) < NEAR_CURSOR) return;
    try { s.dispatchEvent(new MouseEvent('mousemove', { clientX: x, clientY: y, bubbles: true, cancelable: true })); } catch (err) {}
  }
  window.addEventListener('touchend', tapEnd, { capture: true, passive: true });
  window.addEventListener('touchcancel', tapEnd, { capture: true, passive: true });

  // ---- 放大後雙指平移 ----
  // 檢視器原本：雙指平行拖＝捲動遠端、三指拖＝平移放大的畫面。北鼻要放大後改成雙指平移（捲動用滑鼠盤的滾輪）。
  // 做法：只在「畫面有放大」時，於 window 捕捉階段看雙指；前 12px 判斷是平行拖（平移）還是張合（縮放）。
  // 平移就把這組雙指換成合成的三指事件交給檢視器（走它自己的平移）；張合、雙指點（右鍵）、沒放大時都原封不動。
  var cfg = { pan: true };
  var g = null, faking = false, zoomHinted = false;
  function videoEl() { return document.getElementById('screen'); }
  function zoomed() {
    var v = videoEl();
    if (!v || !v.offsetWidth) return false;
    return v.getBoundingClientRect().width > v.offsetWidth * 1.02;
  }
  function center(list) {
    var x = 0, y = 0;
    for (var i = 0; i < list.length; i++) { x += list[i].clientX; y += list[i].clientY; }
    return { x: x / list.length, y: y / list.length };
  }
  function spread(list) { return Math.hypot(list[1].clientX - list[0].clientX, list[1].clientY - list[0].clientY); }
  function fake(type, c) {
    var t = stage();
    if (!t || typeof Touch !== 'function') return false;
    var pts = [], base = 7000;
    if (c) {
      var offs = [[-12, 0], [12, 0], [0, 12]];
      for (var i = 0; i < 3; i++) {
        pts.push(new Touch({ identifier: base + i, target: t, clientX: c.x + offs[i][0], clientY: c.y + offs[i][1] }));
      }
    }
    var live = type === 'touchend' || type === 'touchcancel' ? [] : pts;
    faking = true;
    try {
      t.dispatchEvent(new TouchEvent(type, { touches: live, targetTouches: live, changedTouches: pts.length ? pts : live, bubbles: true, cancelable: true }));
    } catch (e) { faking = false; return false; }
    faking = false;
    return true;
  }
  function inStage(e) { var t = stage(); return t && e.target && t.contains(e.target); }
  function swallow(e) { if (e.cancelable) e.preventDefault(); e.stopImmediatePropagation(); }
  function endPan() {
    if (g && g.kind === 'pan') fake('touchend', null);
    g = null;
  }
  window.addEventListener('touchstart', function (e) {
    if (faking || !cfg.pan || !inStage(e)) return;
    if (g && g.kind === 'pan') { swallow(e); return; }
    g = null;
    if (e.touches.length !== 2) return;
    if (zoomed()) {
      var c = center(e.touches);
      g = { kind: 'watch', start: c, last: c, span: spread(e.touches) };
    } else if (!zoomHinted) {
      g = { kind: 'pinch' }; // 沒放大：不插手，只在放開時看是不是放大了（第一次放大的提示）
    }
  }, { capture: true, passive: false });
  window.addEventListener('touchmove', function (e) {
    if (faking || !g) return;
    if (g.kind === 'pinch') return;
    if (g.kind === 'pan') {
      swallow(e);
      if (e.touches.length === 2) { g.last = center(e.touches); fake('touchmove', g.last); }
      return;
    }
    if (e.touches.length !== 2) { g = null; return; }
    var c = center(e.touches), travel = Math.hypot(c.x - g.start.x, c.y - g.start.y), ds = Math.abs(spread(e.touches) - g.span);
    if (Math.max(travel, ds) < 12) { swallow(e); return; } // 判斷期：不讓檢視器先送捲輪
    if (ds >= travel * 0.7 && ds >= 10) { g.kind = 'pinch'; return; }
    swallow(e);
    g.kind = 'pan';
    if (!fake('touchstart', g.start) || !fake('touchmove', c)) { g = null; return; }
    g.last = c;
  }, { capture: true, passive: false });
  function onEnd(e) {
    if (faking) return;
    if (g && g.kind === 'pan') {
      swallow(e);
      if (e.touches.length === 0) endPan();
      return;
    }
    if (g && g.kind === 'pinch' && e.touches.length === 0) {
      g = null;
      setTimeout(function () {
        if (!zoomHinted && zoomed() && window.RemoGateEvent) { zoomHinted = true; RemoGateEvent.postMessage('zoomed'); }
      }, 150);
      return;
    }
    if (e.touches.length === 0) g = null;
  }
  window.addEventListener('touchend', onEnd, { capture: true, passive: false });
  window.addEventListener('touchcancel', function (e) {
    if (faking) return;
    if (g && g.kind === 'pan') { swallow(e); fake('touchcancel', null); }
    g = null;
  }, { capture: true, passive: false });
  // App 進背景、轉向、結束連線：收掉進行中的合成手勢，檢視器不會以為還有手指按著。
  function releaseGesture() { if (g && g.kind === 'pan') fake('touchcancel', null); g = null; return true; }
  function config(o) {
    if (o && typeof o.pan === 'boolean') cfg.pan = o.pan;
    if (o && typeof o.tap === 'boolean') tapCfg.on = o.tap;
    if (o && o.zoomHintShown) zoomHinted = true;
    if (!cfg.pan) releaseGesture();
    if (o && o.aria) setAria(o.aria);
    return true;
  }
  // 報讀名稱改成 App 的中文。檢視器換語言（data-i18n-aria）會蓋回英文，所以只盯這三個元素的 aria-label 改回來。
  var aria = null, ariaObs = null;
  function ariaTargets() {
    return { left: document.querySelector('#mouseDock .mouseLeft'), wheel: document.getElementById('mouseWheel'), right: document.querySelector('#mouseDock .mouseRight') };
  }
  function applyAria() {
    if (!aria) return;
    var t = ariaTargets();
    for (var k in t) { if (t[k] && aria[k] && t[k].getAttribute('aria-label') !== aria[k]) t[k].setAttribute('aria-label', aria[k]); }
  }
  function setAria(a) {
    aria = a;
    applyAria();
    if (!ariaObs && typeof MutationObserver === 'function') {
      ariaObs = new MutationObserver(applyAria);
      var t = ariaTargets();
      for (var k in t) { if (t[k]) ariaObs.observe(t[k], { attributes: true, attributeFilter: ['aria-label'] }); }
    }
  }

  window.__remogate = {
    keys: keys, text: text, style: style, config: config, releaseGesture: releaseGesture,
    ready: function () { return !!stage(); }
  };
  return true;
})();
''';
