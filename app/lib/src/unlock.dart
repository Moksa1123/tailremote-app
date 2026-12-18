// SPDX-License-Identifier: AGPL-3.0-only
// 一鍵解鎖（第三階段補充 §9.4、§9.6）：電腦的登入密碼加密存在手機，按「解鎖」→ 確認是登入畫面 → 驗證 → 逐鍵送出。
//
// - 密碼用 flutter_secure_storage 的 AndroidOptions.biometric 存：AES-GCM，金鑰在 Android Keystore，
//   產生時 setUserAuthenticationRequired(true)（enforceBiometrics），每次讀寫都要重新驗證（requireBiometricsPerOperation），
//   指紋、臉或手機 PIN 都可以。金鑰跟著驗證走，不是只在畫面上擋一道。
// - 「這台有沒有存密碼」另外記在 SharedPreferences（不含密碼），查詢時不用驗證。
// - 逐鍵送 key 事件（美式鍵位＋Shift），不走 text：登入畫面收不收得到 Unicode 文字，TailRemote 原始碼看不出來（§9.3）。
// - 密碼不寫 log，也不放進例外訊息。
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'remote_input.dart';
import 'remote_keys.dart';

/// 美式鍵盤：字元 → (code, 要不要 Shift)。只收可列印的 ASCII。
const Map<String, (String, bool)> _symbols = {
  ' ': ('Space', false),
  '`': ('Backquote', false), '~': ('Backquote', true),
  '-': ('Minus', false), '_': ('Minus', true),
  '=': ('Equal', false), '+': ('Equal', true),
  '[': ('BracketLeft', false), '{': ('BracketLeft', true),
  ']': ('BracketRight', false), '}': ('BracketRight', true),
  '\\': ('Backslash', false), '|': ('Backslash', true),
  ';': ('Semicolon', false), ':': ('Semicolon', true),
  "'": ('Quote', false), '"': ('Quote', true),
  ',': ('Comma', false), '<': ('Comma', true),
  '.': ('Period', false), '>': ('Period', true),
  '/': ('Slash', false), '?': ('Slash', true),
  '!': ('Digit1', true), '@': ('Digit2', true), '#': ('Digit3', true), r'$': ('Digit4', true), '%': ('Digit5', true),
  '^': ('Digit6', true), '&': ('Digit7', true), '*': ('Digit8', true), '(': ('Digit9', true), ')': ('Digit0', true),
};

(String, bool)? usKey(String ch) {
  if (ch.length != 1) return null;
  final u = ch.codeUnitAt(0);
  if (u >= 0x61 && u <= 0x7a) return ('Key${ch.toUpperCase()}', false); // a-z
  if (u >= 0x41 && u <= 0x5a) return ('Key$ch', true); // A-Z
  if (u >= 0x30 && u <= 0x39) return ('Digit$ch', false);
  return _symbols[ch];
}

/// 密碼能不能用按鍵打出來（只限美式鍵盤上的英數與符號）。空的也不行。
bool passwordSupported(String pw) => pw.isNotEmpty && pw.split('').every((c) => usKey(c) != null);

/// 一個字元的按鍵：要 Shift 的就 Shift↓ 鍵↓ 鍵↑ Shift↑，每個字元自成一組，中途停下也不會卡住 Shift。
List<KeyStroke> charStrokes(String ch) {
  final k = usKey(ch);
  if (k == null) throw ArgumentError('unsupported character');
  final (code, shift) = k;
  if (!shift) return [KeyStroke(code, down: true), KeyStroke(code, down: false)];
  const s = {Mod.shift};
  return [
    const KeyStroke('ShiftLeft', down: true, mods: s),
    KeyStroke(code, down: true, mods: s),
    KeyStroke(code, down: false, mods: s),
    const KeyStroke('ShiftLeft', down: false),
  ];
}

/// 存密碼的地方（測試換成假的）。
abstract class SecretStore {
  /// 讀密碼；會跳出驗證。使用者取消或驗證失敗丟 [UnlockAuthException]；讀不出來（例如換手機後金鑰不在了）回 null。
  Future<String?> read(String hostId);

  /// 寫密碼；也會跳出驗證。
  Future<void> write(String hostId, String password);

  Future<void> delete(String hostId);
}

class UnlockAuthException implements Exception {
  const UnlockAuthException();
}

/// 手機沒設螢幕鎖（PIN／圖形／密碼／指紋），不能存密碼。
class UnlockNoScreenLockException implements Exception {
  const UnlockNoScreenLockException();
}

/// 存取失敗（不是使用者取消）：[reason] 是套件的錯誤訊息，已經把電腦位址遮掉，可以顯示給使用者或截圖回報。
class UnlockStorageException implements Exception {
  const UnlockStorageException(this.reason);
  final String reason;

  @override
  String toString() => reason;
}

/// 錯誤訊息只留第一行、遮掉 key（含電腦位址），最多 160 字。
String storageReason(Object e, String hostId) {
  var m = e is PlatformException ? (e.message ?? e.code) : '$e';
  m = m.split('\n').first.replaceAll('pw:$hostId', '(key)').replaceAll(hostId, '(host)');
  return m.length > 160 ? '${m.substring(0, 160)}…' : m;
}

/// 把套件丟出的錯誤分類；訊息裡只有錯誤原因，沒有密碼。
/// 套件的 PlatformException.code 一律是 "Exception encountered"，只能看 message 開頭（11.2.0 原始碼）：
/// - "BIOMETRIC_UNAVAILABLE: …"：手機沒設螢幕鎖（產生金鑰時）
/// - "Biometric authentication error [碼]: …"：BiometricPrompt 的 onAuthenticationError（取消、太多次失敗）
/// 其他（例如拿掉螢幕鎖後金鑰作廢、資料壞掉）一律回 null＝當成讀不出來，讓使用者重設，不會一直誤報「已取消」。
Exception? classifyStorageError(Object e) {
  final m = e is PlatformException ? (e.message ?? '') : '$e';
  if (m.startsWith('BIOMETRIC_UNAVAILABLE')) return const UnlockNoScreenLockException();
  if (m.startsWith('Biometric authentication error')) return const UnlockAuthException();
  return null;
}

class SecureSecretStore implements SecretStore {
  SecureSecretStore({String? title, String? subtitle, String? cancel})
    : _storage = FlutterSecureStorage(
        aOptions: AndroidOptions.biometric(
          enforceBiometrics: true,
          requireBiometricsPerOperation: true,
          storageNamespace: 'remogate_unlock',
          biometricPromptTitle: title,
          biometricPromptSubtitle: subtitle,
          biometricPromptNegativeButton: cancel,
        ),
      );

  final FlutterSecureStorage _storage;

  static String _key(String hostId) => 'pw:$hostId';

  @override
  Future<String?> read(String hostId) async {
    try {
      return await _storage.read(key: _key(hostId));
    } catch (e) {
      // 驗證取消／失敗照實丟出；其他錯誤（例如換手機後金鑰不在）當成沒存。
      throw classifyStorageError(e) ?? UnlockStorageException(storageReason(e, hostId));
    }
  }

  @override
  Future<void> write(String hostId, String password) async {
    try {
      await _storage.write(key: _key(hostId), value: password);
    } catch (e) {
      throw classifyStorageError(e) ?? UnlockStorageException(storageReason(e, hostId));
    }
  }

  @override
  Future<void> delete(String hostId) async {
    try {
      await _storage.delete(key: _key(hostId));
    } catch (_) {}
  }
}

/// 每台電腦的解鎖設定（不含密碼）：有沒有存密碼、Windows 要不要先送 Ctrl+Alt+Del。
class UnlockSettings {
  UnlockSettings({SecretStore? secrets}) : secrets = secrets ?? SecureSecretStore();

  final SecretStore secrets;

  static String _has(String id) => 'remogate.unlock.has.$id';
  static String _cad(String id) => 'remogate.unlock.cad.$id';

  Future<bool> hasPassword(String id) async => (await SharedPreferences.getInstance()).getBool(_has(id)) ?? false;

  Future<bool> sendCad(String id) async => (await SharedPreferences.getInstance()).getBool(_cad(id)) ?? false;

  Future<void> setSendCad(String id, bool v) async => (await SharedPreferences.getInstance()).setBool(_cad(id), v);

  /// 存密碼（會跳出驗證）；驗證取消丟 [UnlockAuthException]，什麼都不改。
  Future<void> save(String id, String password) async {
    if (!passwordSupported(password)) throw ArgumentError('unsupported password');
    await secrets.write(id, password);
    await (await SharedPreferences.getInstance()).setBool(_has(id), true);
  }

  Future<void> forget(String id) async {
    await secrets.delete(id);
    final p = await SharedPreferences.getInstance();
    await p.remove(_has(id));
    await p.remove(_cad(id));
  }

  /// 讀密碼（會跳出驗證）。讀不出來就清掉「有存」的記號，回 null，讓使用者重設。
  /// 手機的螢幕鎖被拿掉：Android 會讓綁定驗證的金鑰作廢，密碼一起清掉，丟 [UnlockNoScreenLockException]。
  Future<String?> read(String id) async {
    final String? pw;
    try {
      pw = await secrets.read(id);
    } on UnlockNoScreenLockException {
      await forget(id);
      rethrow;
    } on UnlockStorageException {
      // 讀不出來（例如換手機後金鑰不在、資料壞掉）：清掉記號讓使用者重設，原因照實往上丟。
      await forget(id);
      rethrow;
    }
    if (pw == null || !passwordSupported(pw)) {
      await forget(id);
      return null;
    }
    return pw;
  }
}
