// SPDX-License-Identifier: AGPL-3.0-only
// 按鍵 → 事件清單（純函式，第三階段補充 §5-3）。
//
// TailRemote 主機只看 event.code、不看修飾鍵旗標（Windows Input.cpp 228–234），
// 所以組合鍵要依序送：修飾鍵按下 → 鍵按下 → 鍵放開 → 修飾鍵反序放開。
// 檢視器看到 Ctrl+Alt+Delete（ctrlKey、altKey 為真，metaKey 為假）且主機是 Windows 時，
// 會改送 SAS（input.js 449–455）；Mac／Linux 主機沒有這條路。
import 'remote_input.dart';

/// 一個鍵盤事件：按下或放開某個 DOM code，以及當下的修飾鍵旗標。
class KeyStroke {
  const KeyStroke(this.code, {required this.down, this.mods = const {}});
  final String code;
  final bool down;
  final Set<Mod> mods;

  /// 給 bridge JS 的精簡格式：[1 按下／0 放開, code, ctrl, alt, shift, meta]。
  List<Object> toJson() =>
      [down ? 1 : 0, code, mods.contains(Mod.ctrl), mods.contains(Mod.alt), mods.contains(Mod.shift), mods.contains(Mod.meta)];

  @override
  bool operator ==(Object other) =>
      other is KeyStroke && other.code == code && other.down == down && other.mods.length == mods.length && other.mods.containsAll(mods);

  @override
  int get hashCode => Object.hash(code, down, Object.hashAllUnordered(mods));

  @override
  String toString() => '${down ? '↓' : '↑'}$code${mods.isEmpty ? '' : '{${mods.map((m) => m.name).join(',')}}'}';
}

const Map<Mod, String> modCode = {Mod.ctrl: 'ControlLeft', Mod.alt: 'AltLeft', Mod.shift: 'ShiftLeft', Mod.meta: 'MetaLeft'};

const Map<String, Mod> _selfMod = {
  'ControlLeft': Mod.ctrl, 'ControlRight': Mod.ctrl, 'AltLeft': Mod.alt, 'AltRight': Mod.alt,
  'ShiftLeft': Mod.shift, 'ShiftRight': Mod.shift, 'MetaLeft': Mod.meta, 'MetaRight': Mod.meta,
};

/// 修飾鍵固定順序（Ctrl、Alt、Shift、Meta），跟使用者按的順序無關，結果可預期。
List<Mod> _ordered(Iterable<Mod> mods) => Mod.values.where(mods.contains).toList();

/// 把一個按鍵組合展開成事件清單。
List<KeyStroke> strokesFor(KeyCombo combo) {
  final out = <KeyStroke>[];
  final held = <Mod>{};
  final mods = _ordered(combo.mods);
  for (final m in mods) {
    held.add(m);
    out.add(KeyStroke(modCode[m]!, down: true, mods: {...held}));
  }
  final self = _selfMod[combo.code];
  out.add(KeyStroke(combo.code, down: true, mods: {...held, ?self}));
  out.add(KeyStroke(combo.code, down: false, mods: {...held}..remove(self)));
  for (final m in mods.reversed) {
    held.remove(m);
    out.add(KeyStroke(modCode[m]!, down: false, mods: {...held}));
  }
  return out;
}

/// 四個修飾鍵都放開（防止遠端卡鍵，§5-2）。
const List<KeyStroke> releaseAllMods = [
  KeyStroke('ControlLeft', down: false),
  KeyStroke('AltLeft', down: false),
  KeyStroke('ShiftLeft', down: false),
  KeyStroke('MetaLeft', down: false),
];

/// Mac 主機對照表沒有（PrintScreen、播放鍵）或會變成別的鍵（Insert→Help）。
const _notOnMac = {'Insert', 'PrintScreen', 'MediaPlayPause', 'MediaTrackNext', 'MediaTrackPrevious'};

bool isCtrlAltDel(KeyCombo c) =>
    c.code == 'Delete' && c.mods.contains(Mod.ctrl) && c.mods.contains(Mod.alt) && !c.mods.contains(Mod.meta);

/// 這個鍵在這種主機上送不送得到（2026-12-18 原始碼查證＋實測，第三階段補充 §2、§6）。
/// [os] 為 null＝還不知道主機作業系統：全部顯示，但 Ctrl+Alt+Del 仍只給 Windows。
bool keyAvailable(KeyCombo c, HostOs? os) {
  if (isCtrlAltDel(c)) return os == HostOs.windows;
  if (os == HostOs.macos && _notOnMac.contains(c.code)) return false;
  return true;
}
