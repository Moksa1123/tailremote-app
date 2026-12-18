// SPDX-License-Identifier: AGPL-3.0-only
// 一鍵解鎖（第三階段補充 §9.4、§9.6）：密碼轉按鍵、設定的存取、密碼設定頁。
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/src/remote_input.dart';
import 'package:remogate/src/unlock.dart';
import 'package:remogate/src/ui/app_theme.dart';
import 'package:remogate/src/ui/locale.dart';
import 'package:remogate/src/ui/unlock_settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 假的加密儲存：可以模擬驗證取消、沒設螢幕鎖、讀不出來。
class FakeSecretStore implements SecretStore {
  final data = <String, String>{};
  Object? failWith;
  bool unreadable = false;
  int reads = 0;

  @override
  Future<String?> read(String hostId) async {
    reads++;
    if (failWith != null) throw failWith!;
    return unreadable ? null : data[hostId];
  }

  @override
  Future<void> write(String hostId, String password) async {
    if (failWith != null) throw failWith!;
    data[hostId] = password;
  }

  @override
  Future<void> delete(String hostId) async => data.remove(hostId);
}

const id = 'https://studio.example.ts.net:7443';

void main() {
  group('密碼轉按鍵（美式鍵位）', () {
    test('小寫、大寫、數字、符號', () {
      expect(charStrokes('a').map((s) => '$s'), ['↓KeyA', '↑KeyA']);
      expect(charStrokes('7').map((s) => '$s'), ['↓Digit7', '↑Digit7']);
      expect(charStrokes('B').map((s) => '$s'), ['↓ShiftLeft{shift}', '↓KeyB{shift}', '↑KeyB{shift}', '↑ShiftLeft']);
      expect(charStrokes('!').map((s) => '$s'), ['↓ShiftLeft{shift}', '↓Digit1{shift}', '↑Digit1{shift}', '↑ShiftLeft']);
      expect(charStrokes('/').map((s) => '$s'), ['↓Slash', '↑Slash']);
      expect(charStrokes(' ').map((s) => '$s'), ['↓Space', '↑Space']);
    });

    test('鍵盤上打得出來的 ASCII 都支援；中文、全形、emoji、空的不支援', () {
      final all = String.fromCharCodes([for (var c = 0x20; c < 0x7f; c++) c]);
      expect(passwordSupported(all), isTrue);
      expect(passwordSupported(''), isFalse);
      expect(passwordSupported('密碼123'), isFalse);
      expect(passwordSupported('ａｂｃ'), isFalse);
      expect(passwordSupported('pass😀'), isFalse);
      expect(passwordSupported('tab\t'), isFalse);
    });
  });

  test('原生保管的錯誤碼分類：沒螢幕鎖／取消／其他照實帶原因', () {
    PlatformException p(String code, String m) => PlatformException(code: code, message: m);
    expect(classifyVaultError(p('NO_SCREEN_LOCK', 'device has no screen lock'), id), isA<UnlockNoScreenLockException>());
    expect(classifyVaultError(p('AUTH', '[10] canceled'), id), isA<UnlockAuthException>());
    expect(classifyVaultError(p('AUTH_ERROR', '[7] Too many attempts'), id), isA<UnlockAuthErrorException>());
    expect(classifyVaultError(p('NEED_BIOMETRIC', 'At least one biometric must be enrolled'), id), isA<UnlockNeedBiometricException>());
    final inv = classifyVaultError(p('INVALIDATED', 'key invalidated'), id);
    expect(inv, isA<UnlockStorageException>());
    expect('$inv', 'INVALIDATED: key invalidated');
    // 驗證被鎖定等非取消錯誤：不能說成「已取消」，要讓使用者看到原因
    expect('${classifyVaultError(p('ERROR', 'IllegalStateException: x'), id)}', 'ERROR: IllegalStateException: x');
  });

  test('失敗原因：只留第一行、遮掉電腦位址', () {
    final e = PlatformException(code: 'ERROR', message: 'IllegalStateException: bad state for $id\nstack…');
    final r = storageReason(e, id);
    expect(r, 'IllegalStateException: bad state for (host)');
    expect(r, isNot(contains('example')));
  });

  group('UnlockSettings', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('存、讀、刪；「有存」的記號不含密碼', () async {
      final f = FakeSecretStore();
      final s = UnlockSettings(secrets: f);
      expect(await s.hasPassword(id), isFalse);
      await s.save(id, 'Hunter2!');
      expect(await s.hasPassword(id), isTrue);
      final prefs = await SharedPreferences.getInstance();
      for (final k in prefs.getKeys()) {
        expect('${prefs.get(k)}', isNot(contains('Hunter2')));
      }
      expect(await s.read(id), 'Hunter2!');
      await s.setSendCad(id, true);
      await s.forget(id);
      expect(await s.hasPassword(id), isFalse);
      expect(await s.sendCad(id), isFalse);
      expect(f.data, isEmpty);
    });

    test('驗證取消：不改任何東西，例外照實丟出', () async {
      final f = FakeSecretStore()..failWith = const UnlockAuthException();
      final s = UnlockSettings(secrets: f);
      await expectLater(s.save(id, 'abc'), throwsA(isA<UnlockAuthException>()));
      expect(await s.hasPassword(id), isFalse);
    });

    test('驗證被鎖住（錯太多次、逾時）：密碼留著，原因照實丟出', () async {
      final f = FakeSecretStore();
      final s = UnlockSettings(secrets: f);
      await s.save(id, 'abc');
      f.failWith = classifyVaultError(PlatformException(code: 'AUTH_ERROR', message: '[7] Too many attempts'), id);
      await expectLater(s.read(id), throwsA(isA<UnlockAuthErrorException>()));
      expect(await s.hasPassword(id), isTrue);
      expect(f.data[id], 'abc');
    });

    test('讀不出來（例如換手機後金鑰不在）：當成沒存，清掉記號讓使用者重設', () async {
      final f = FakeSecretStore();
      final s = UnlockSettings(secrets: f);
      await s.save(id, 'abc');
      f.unreadable = true;
      expect(await s.read(id), isNull);
      expect(await s.hasPassword(id), isFalse);
    });

    test('不支援的密碼不存', () async {
      final s = UnlockSettings(secrets: FakeSecretStore());
      expect(() => s.save(id, '密碼'), throwsArgumentError);
      expect(await s.hasPassword(id), isFalse);
    });
  });

  group('登入密碼設定頁', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    Future<FakeSecretStore> open(WidgetTester tester, {HostOs? os = HostOs.windows, double scale = 1}) async {
      final f = FakeSecretStore();
      await tester.pumpWidget(MaterialApp(
        locale: appLocale,
        supportedLocales: const [appLocale],
        localizationsDelegates: appLocalizationsDelegates,
        theme: buildAppTheme(Brightness.light),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: UnlockSettingsPage(hostId: id, name: 'Studio PC', os: os, settings: UnlockSettings(secrets: f), secureWindow: false),
      ));
      await tester.pumpAndSettle();
      return f;
    }

    testWidgets('密碼欄：隱藏、不給輸入法記憶或建議', (tester) async {
      await open(tester);
      final field = tester.widget<TextField>(find.byKey(const Key('unlock-password')));
      expect(field.obscureText, isTrue);
      expect(field.enableSuggestions, isFalse);
      expect(field.autocorrect, isFalse);
      expect(field.enableIMEPersonalizedLearning, isFalse);
      expect(field.keyboardType, TextInputType.visiblePassword);
    });

    testWidgets('存好顯示「已設定」、可刪除；中文密碼擋下來', (tester) async {
      final f = await open(tester);
      expect(find.text('未設定'), findsOneWidget);
      expect(find.byKey(const Key('unlock-forget')), findsNothing);
      await tester.enterText(find.byKey(const Key('unlock-password')), '密碼');
      await tester.tap(find.byKey(const Key('unlock-save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('只能用英文字母'), findsOneWidget);
      expect(f.data, isEmpty);

      await tester.enterText(find.byKey(const Key('unlock-password')), 'Hunter2!');
      await tester.tap(find.byKey(const Key('unlock-save')));
      await tester.pumpAndSettle();
      expect(f.data[id], 'Hunter2!');
      expect(find.text('已設定'), findsOneWidget);
      expect(tester.widget<TextField>(find.byKey(const Key('unlock-password'))).controller!.text, isEmpty); // 存完清空

      await tester.ensureVisible(find.byKey(const Key('unlock-forget')));
      await tester.tap(find.byKey(const Key('unlock-forget')));
      await tester.pumpAndSettle();
      expect(f.data, isEmpty);
      expect(find.text('未設定'), findsOneWidget);
    });

    testWidgets('手機沒設螢幕鎖：說明原因，不存', (tester) async {
      final f = await open(tester);
      f.failWith = const UnlockNoScreenLockException();
      await tester.enterText(find.byKey(const Key('unlock-password')), 'abc');
      await tester.tap(find.byKey(const Key('unlock-save')));
      await tester.pumpAndSettle();
      expect(find.textContaining('沒有設定螢幕鎖'), findsOneWidget);
      expect(find.text('未設定'), findsOneWidget);
    });

    testWidgets('存檔失敗（不是取消）：欄位下直接寫出原因，狀態維持未設定', (tester) async {
      final f = await open(tester);
      f.failWith = const UnlockStorageException('StrongBox key generation failed');
      await tester.enterText(find.byKey(const Key('unlock-password')), 'abc');
      await tester.tap(find.byKey(const Key('unlock-save')));
      await tester.pumpAndSettle();
      expect(find.text('儲存失敗：StrongBox key generation failed'), findsOneWidget);
      expect(find.text('未設定'), findsOneWidget);
      // 取消驗證：設定頁自己的說法，不是解鎖流程的「沒有送出任何按鍵」
      f.failWith = const UnlockAuthException();
      await tester.tap(find.byKey(const Key('unlock-save')));
      await tester.pumpAndSettle();
      expect(find.text('已取消驗證，密碼沒有儲存'), findsOneWidget);
    });

    testWidgets('Mac 不顯示 Ctrl+Alt+Del 開關；Windows 有', (tester) async {
      await open(tester, os: HostOs.macos);
      expect(find.byKey(const Key('unlock-cad')), findsNothing);
      expect(find.textContaining('Remote unlock'), findsOneWidget);
      await open(tester, os: HostOs.windows);
      expect(find.byKey(const Key('unlock-cad')), findsOneWidget);
    });

    testWidgets('窄手機、字級 2 倍不溢出', (tester) async {
      tester.view.physicalSize = const Size(320, 690) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await open(tester, scale: 2);
      expect(tester.takeException(), isNull);
    });
  });
}
