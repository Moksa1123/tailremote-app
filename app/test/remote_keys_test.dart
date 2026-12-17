// SPDX-License-Identifier: AGPL-3.0-only
// 按鍵 → 事件清單的純函式（第三階段補充 §5-3）。
import 'package:flutter_test/flutter_test.dart';
import 'package:remogate/src/remote_input.dart';
import 'package:remogate/src/remote_keys.dart';

KeyStroke d(String c, [Set<Mod> m = const {}]) => KeyStroke(c, down: true, mods: m);
KeyStroke u(String c, [Set<Mod> m = const {}]) => KeyStroke(c, down: false, mods: m);

void main() {
  test('Ctrl+C：修飾鍵先按、最後放', () {
    expect(strokesFor(const KeyCombo('KeyC', [Mod.ctrl])), [
      d('ControlLeft', {Mod.ctrl}),
      d('KeyC', {Mod.ctrl}),
      u('KeyC', {Mod.ctrl}),
      u('ControlLeft'),
    ]);
  });

  test('⌘⇧4：修飾鍵順序固定（Shift 在 Meta 前），跟傳入順序無關', () {
    final s = strokesFor(const KeyCombo('Digit4', [Mod.meta, Mod.shift]));
    expect(s, [
      d('ShiftLeft', {Mod.shift}),
      d('MetaLeft', {Mod.shift, Mod.meta}),
      d('Digit4', {Mod.shift, Mod.meta}),
      u('Digit4', {Mod.shift, Mod.meta}),
      u('MetaLeft', {Mod.shift}),
      u('ShiftLeft'),
    ]);
  });

  test('Ctrl+Alt+Del：Delete 按下時 ctrlKey、altKey 為真、metaKey 為假（檢視器據此改送 SAS）', () {
    const c = KeyCombo('Delete', [Mod.ctrl, Mod.alt]);
    expect(isCtrlAltDel(c), isTrue);
    final del = strokesFor(c).firstWhere((k) => k.code == 'Delete' && k.down);
    expect(del.toJson(), [1, 'Delete', true, true, false, false]);
    expect(isCtrlAltDel(const KeyCombo('Delete', [Mod.ctrl, Mod.alt, Mod.meta])), isFalse);
  });

  test('F5：單鍵只有按下、放開', () {
    expect(strokesFor(const KeyCombo('F5')), [d('F5'), u('F5')]);
  });

  test('單獨按修飾鍵：按下時自己的旗標為真、放開時為假', () {
    expect(strokesFor(const KeyCombo('MetaLeft')), [d('MetaLeft', {Mod.meta}), u('MetaLeft')]);
  });

  test('依主機作業系統擋掉送不到的鍵', () {
    const ins = KeyCombo('Insert'), prt = KeyCombo('PrintScreen'), cad = KeyCombo('Delete', [Mod.ctrl, Mod.alt]);
    expect(keyAvailable(ins, HostOs.macos), isFalse); // Mac 會變成 Help 鍵
    expect(keyAvailable(prt, HostOs.macos), isFalse); // Mac 對照表沒有
    expect(keyAvailable(const KeyCombo('MediaPlayPause'), HostOs.macos), isFalse);
    expect(keyAvailable(const KeyCombo('AudioVolumeUp'), HostOs.macos), isTrue);
    expect(keyAvailable(ins, HostOs.windows), isTrue);
    expect(keyAvailable(prt, HostOs.linux), isTrue);
    expect(keyAvailable(cad, HostOs.windows), isTrue);
    expect(keyAvailable(cad, HostOs.macos), isFalse);
    expect(keyAvailable(cad, HostOs.linux), isFalse);
    // 不知道作業系統：其他鍵都顯示，Ctrl+Alt+Del 仍只給 Windows
    expect(keyAvailable(ins, null), isTrue);
    expect(keyAvailable(cad, null), isFalse);
  });

  test('放開全部修飾鍵', () {
    expect(releaseAllMods.map((k) => k.code), ['ControlLeft', 'AltLeft', 'ShiftLeft', 'MetaLeft']);
    expect(releaseAllMods.every((k) => !k.down && k.mods.isEmpty), isTrue);
  });

  test('作業系統判斷：不知道就是 null', () {
    expect(hostOsTryFrom('darwin'), HostOs.macos);
    expect(hostOsTryFrom('windows'), HostOs.windows);
    expect(hostOsTryFrom(null), isNull);
    expect(hostOsTryFrom('?'), isNull);
  });
}
