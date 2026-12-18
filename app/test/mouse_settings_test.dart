// SPDX-License-Identifier: AGPL-3.0-only
// 「滑鼠與觸控」：設定存讀、CSS 產生、設定頁（一行說明、改了馬上生效、恢復預設）。
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/src/mouse_settings.dart';
import 'package:remogate/src/remote_input.dart';
import 'package:remogate/src/ui/app_theme.dart';
import 'package:remogate/src/ui/locale.dart';
import 'package:remogate/src/ui/mouse_settings_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('viewerCss', () {
    test('什麼都沒改就不注入', () {
      expect(viewerCss(), isNull);
    });

    test('只放大游標：不碰滑鼠盤', () {
      final css = viewerCss(cursorScale: 1.6)!;
      expect(css, contains('#touchCursor svg{scale:1.60!important}'));
      expect(css, contains('#touchCursor.pressed svg{scale:1.38!important}'));
      expect(css, isNot(contains('#mouseDock')));
    });

    test('按鍵至少 48；標籤會跳脫，不能弄壞 CSS', () {
      const d = DockPlacement(vertical: true, right: 16, bottom: 8);
      final css = viewerCss(dock: d, leftLabel: 'a"}b', rightLabel: 'R')!;
      expect(css, contains(r'content:"a\"}b"'));
      expect(css, contains('height:48.0px'));
      expect(css, contains('right:16.0px'));
      expect(css, contains('bottom:8.0px'));
      expect(d.extent, (56.0, 200.0));
      expect(const DockPlacement(vertical: false, right: 0, bottom: 8, large: true).extent, (240.0, 64.0));
    });
  });

  group('MouseSettings', () {
    test('讀取存過的值；壞掉的值用預設', () async {
      SharedPreferences.setMockInitialValues({
        'remogate.mouse.dock': 'original',
        'remogate.mouse.size': 'huge',
        'remogate.mouse.cursor': 'large',
        'remogate.mouse.twoFingerPan': false,
      });
      final s = MouseSettings();
      await s.load();
      expect(s.dock, MouseDockStyle.original);
      expect(s.size, MouseDockSize.normal);
      expect(s.cursor, CursorSize.large);
      expect(s.twoFingerPan, isFalse);
      expect(s.tapAtFinger, isTrue);
      expect(s.isDefault, isFalse);
    });

    test('改了會存；恢復預設不動「提示看過」', () async {
      SharedPreferences.setMockInitialValues({});
      final s = MouseSettings();
      s.setCursor(CursorSize.xlarge);
      s.markZoomHintShown();
      await Future<void>.delayed(Duration.zero);
      final p = await SharedPreferences.getInstance();
      expect(p.getString('remogate.mouse.cursor'), 'xlarge');
      s.reset();
      expect(s.isDefault, isTrue);
      expect(s.zoomHintShown, isTrue);
      expect(cursorScale(CursorSize.normal), 1);
    });
  });

  group('設定頁', () {
    Widget app(MouseSettings s) => MaterialApp(
      locale: appLocale,
      supportedLocales: const [appLocale],
      localizationsDelegates: appLocalizationsDelegates,
      theme: buildAppTheme(Brightness.light),
      home: MouseSettingsPage(settings: s),
    );

    testWidgets('每項都有說明；點了馬上改；恢復預設', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final s = MouseSettings();
      await tester.pumpWidget(app(s));
      expect(find.text('滑鼠與觸控'), findsOneWidget);
      expect(find.text('直著拿放在下方、橫著拿放在右側，不擋畫面。'), findsOneWidget);
      final reset = find.byKey(const Key('mouse-reset'));
      await tester.scrollUntilVisible(reset, 100);
      expect(tester.widget<ButtonStyleButton>(reset).onPressed, isNull); // 已是預設
      await tester.scrollUntilVisible(find.text('特大'), -100);

      await tester.tap(find.text('特大'));
      await tester.pump();
      expect(s.cursor, CursorSize.xlarge);

      await tester.scrollUntilVisible(find.text('TailRemote 原樣'), -100);
      await tester.ensureVisible(find.text('TailRemote 原樣'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('TailRemote 原樣'));
      await tester.pump();
      expect(s.dock, MouseDockStyle.original);
      expect(find.byKey(const Key('mouse-size')), findsNothing); // 原樣不能調大小
      expect(find.text('用 TailRemote 原本的半圓形滑鼠，浮在畫面下方中間。'), findsOneWidget);

      await tester.scrollUntilVisible(find.byKey(const Key('two-finger-pan')), 100);
      await tester.tap(find.byKey(const Key('two-finger-pan')));
      await tester.pump();
      expect(s.twoFingerPan, isFalse);

      await tester.scrollUntilVisible(find.byKey(const Key('tap-at-finger')), -100);
      await tester.tap(find.byKey(const Key('tap-at-finger')));
      await tester.pump();
      expect(s.tapAtFinger, isFalse);

      await tester.scrollUntilVisible(reset, 100);
      await tester.tap(reset);
      await tester.pump();
      expect(s.isDefault, isTrue);
      expect(find.text('已恢復預設'), findsOneWidget);
    });

    testWidgets('字級 2x 手機寬度不溢位', (tester) async {
      tester.view.physicalSize = const Size(360, 780) * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(size: Size(360, 780), textScaler: TextScaler.linear(2)),
        child: app(MouseSettings()),
      ));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });
}
