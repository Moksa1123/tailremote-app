// SPDX-License-Identifier: AGPL-3.0-only
// 從 App 原生介面把按鍵、快捷鍵、文字送進 TailRemote 檢視器。
//
// 做法：在 WebView 裡的主機頁面注入一小段 JS（window.__remogate），
// 對 TailRemote 的 #stage 元素派送 KeyboardEvent（它用 event.code 判斷實體鍵位，不檢查 isTrusted），
// 文字則寫進它的 #softKeyboard 欄位再派送 input 事件，走它原本的「文字輸入」路徑（支援中文）。
// 這依賴 TailRemote 檢視器的 DOM（2.1.0／2.2.0 驗證過）；找不到元素時 JS 回傳 false，App 會提示。
import 'dart:convert';

enum Mod { ctrl, alt, shift, meta }

/// 一個按鍵組合，例如 Ctrl+Shift+Esc。code 是 DOM KeyboardEvent.code。
class KeyCombo {
  const KeyCombo(this.code, [this.mods = const []]);
  final String code;
  final List<Mod> mods;

  String toJsCall() => 'window.__remogate&&window.__remogate.combo(${jsonEncode(code)},${jsonEncode(mods.map((m) => m.name).toList())})';
}

class Shortcut {
  const Shortcut(this.label, this.combo, {this.icon});
  final String label;
  final KeyCombo combo;
  final String? icon;
}

/// 主機作業系統。決定 Ctrl 還是 ⌘、Win 鍵叫什麼。
enum HostOs { windows, macos, linux }

HostOs hostOsFrom(String? platform) => switch ((platform ?? '').toLowerCase()) {
      'macos' || 'mac' || 'darwin' => HostOs.macos,
      'linux' || 'omarchy' => HostOs.linux,
      _ => HostOs.windows,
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

/// 特殊鍵列（手機軟體鍵盤打不出來的鍵）。
const List<(String, String)> specialKeys = [
  ('Esc', 'Escape'),
  ('Tab', 'Tab'),
  ('↑', 'ArrowUp'),
  ('↓', 'ArrowDown'),
  ('←', 'ArrowLeft'),
  ('→', 'ArrowRight'),
  ('Enter', 'Enter'),
  ('⌫', 'Backspace'),
  ('Del', 'Delete'),
  ('Home', 'Home'),
  ('End', 'End'),
  ('PgUp', 'PageUp'),
  ('PgDn', 'PageDown'),
  ('Ins', 'Insert'),
  ('PrtSc', 'PrintScreen'),
];

const List<String> functionKeys = ['F1', 'F2', 'F3', 'F4', 'F5', 'F6', 'F7', 'F8', 'F9', 'F10', 'F11', 'F12'];

String textJsCall(String text) => 'window.__remogate?window.__remogate.text(${jsonEncode(text)}):false';

/// 注入到主機頁面的 helper。重複注入沒關係（已存在就跳過）。
const String bridgeJs = r'''
(function () {
  if (window.__remogate) return true;
  var MOD = { ctrl: 'ControlLeft', alt: 'AltLeft', shift: 'ShiftLeft', meta: 'MetaLeft' };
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
  var SELF = { ControlLeft: 'ctrl', ControlRight: 'ctrl', AltLeft: 'alt', AltRight: 'alt',
               ShiftLeft: 'shift', ShiftRight: 'shift', MetaLeft: 'meta', MetaRight: 'meta' };
  function combo(code, mods) {
    if (!stage()) return false;
    var m = {}, i;
    for (i = 0; i < mods.length; i++) { m[mods[i]] = true; send('keydown', MOD[mods[i]], m); }
    var self = SELF[code];
    if (self) m[self] = true;          // 修飾鍵自己按下時，它的旗標也是 true
    send('keydown', code, m);
    if (self) delete m[self];          // 放開時旗標回到 false
    send('keyup', code, m);
    for (i = mods.length - 1; i >= 0; i--) { delete m[mods[i]]; send('keyup', MOD[mods[i]], m); }
    return true;
  }
  function text(s) {
    var f = document.getElementById('softKeyboard');
    if (!f) return false;
    f.value = s;
    f.dispatchEvent(new InputEvent('input', { inputType: 'insertText', data: s, bubbles: true }));
    return true;
  }
  window.__remogate = { combo: combo, text: text, ready: function () { return !!stage(); } };
  return true;
})();
''';
