// SPDX-License-Identifier: AGPL-3.0-only
// 第三階段：連線畫面外殼與鍵盤列（介面規劃書 §3.6、§3.7；第三階段補充 §3、§5）。
// 用假的遠端畫面（程式畫的桌面）與假的遠端輸入（記錄送出的按鍵），不需要真的 WebView。
// 設定 REMOGATE_SPECIMEN_DIR 時把實際畫面存成圖（不放進 git）。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/src/remote_input.dart';
import 'package:remogate/src/remote_keys.dart';
import 'package:remogate/src/ui/app_theme.dart';
import 'package:remogate/src/ui/locale.dart';
import 'package:remogate/src/ui/viewer_shell.dart';

class FakeRemoteInput implements RemoteInput {
  final strokes = <KeyStroke>[];
  final texts = <String>[];

  @override
  Future<bool> keys(List<KeyStroke> s) async {
    strokes.addAll(s);
    return true;
  }

  @override
  Future<bool> text(String t) async {
    texts.add(t);
    return true;
  }

  List<String> get log => [for (final s in strokes) s.toString()];
}

enum Desk { photo, white, black }

/// 假的遠端畫面：黑底＋置中的 16:10 桌面（照片色、全白或全黑），像 TailRemote 等比縮放後的樣子。
class FakeRemoteSurface extends StatelessWidget {
  const FakeRemoteSurface({super.key, this.desk = Desk.photo});
  final Desk desk;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Colors.black,
    child: Center(
      child: AspectRatio(
        aspectRatio: 16 / 10,
        child: CustomPaint(painter: _DeskPainter(desk)),
      ),
    ),
  );
}

class _DeskPainter extends CustomPainter {
  _DeskPainter(this.desk);
  final Desk desk;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    final bg = Paint();
    switch (desk) {
      case Desk.white:
        bg.color = Colors.white;
      case Desk.black:
        bg.color = const Color(0xFF050505);
      case Desk.photo:
        bg.shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF6B7FA8), Color(0xFFE0A070), Color(0xFF3A4A5A)],
        ).createShader(r);
    }
    canvas.drawRect(r, bg);
    // 一個假視窗＋底部 Dock
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s.width * .25, s.height * .25, s.width * .5, s.height * .45), const Radius.circular(8)),
      Paint()..color = const Color(0xFFF2F2F2),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(s.width * .15, s.height * .9, s.width * .7, s.height * .07), const Radius.circular(10)),
      Paint()..color = const Color(0x88FFFFFF),
    );
  }

  @override
  bool shouldRepaint(_DeskPainter old) => old.desk != desk;
}

final _shot = GlobalKey();
final _shell = GlobalKey<ViewerShellState>();

Widget harness(
  FakeRemoteInput input, {
  HostOs? os = HostOs.windows,
  bool keys = false,
  Brightness b = Brightness.light,
  double scale = 1,
  bool a11y = false,
  Desk desk = Desk.photo,
  VoidCallback? onEnd,
  ValueChanged<Rect?>? onHandleRect,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: appLocale,
  supportedLocales: const [appLocale],
  localizationsDelegates: appLocalizationsDelegates,
  theme: buildAppTheme(b),
  builder: (context, child) => RepaintBoundary(
    key: _shot,
    child: MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale), accessibleNavigation: a11y),
      child: child!,
    ),
  ),
  home: ViewerShell(
    key: _shell,
    name: 'Studio MacBook',
    remote: FakeRemoteSurface(desk: desk),
    input: input,
    os: os,
    showKeysInitially: keys,
    onEnd: onEnd ?? () {},
    onReload: () async {},
    onShortcuts: () {},
    onHandleRect: onHandleRect,
  ),
);

void setSize(WidgetTester tester, Size s) {
  tester.view.physicalSize = s * 2;
  tester.view.devicePixelRatio = 2;
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> saveShot(WidgetTester tester, String name) async {
  final dir = Platform.environment['REMOGATE_SPECIMEN_DIR'];
  if (dir == null) return;
  void repaintAll(RenderObject o) {
    o.markNeedsPaint();
    o.visitChildren(repaintAll);
  }

  debugDisableShadows = false;
  repaintAll(_shot.currentContext!.findRenderObject()!);
  await tester.pump();
  await tester.runAsync(() async {
    final img = await (_shot.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
    final data = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$dir/p3_$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
  debugDisableShadows = true;
  repaintAll(_shot.currentContext!.findRenderObject()!);
  await tester.pump();
}

const portrait = Size(393, 852), landscape = Size(852, 393);
final handle = find.bySemanticsLabel(RegExp('^(顯示|收起)工具列\$'));
final endBtn = find.widgetWithText(TextButton, '結束連線');

void main() {
  group('工具列與把手（§3.6）', () {
    testWidgets('直式：最上方常駐工具列，沒有把手', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput()));
      await settle(tester);
      expect(endBtn, findsOneWidget); // 最危險的鍵一律有文字
      for (final t in ['鍵盤', '快捷鍵', '重新整理', '更多']) {
        expect(find.byTooltip(t), findsOneWidget, reason: t);
      }
      expect(tester.getTopLeft(endBtn).dy, lessThan(56));
      expect(handle, findsNothing);
      expect(find.bySemanticsLabel('Studio MacBook 的遠端畫面'), findsOneWidget);
    });

    testWidgets('橫式：把手預設右側、垂直置中，離邊至少 16；點開工具列、再點收起', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      Rect? reported;
      await tester.pumpWidget(harness(FakeRemoteInput(), onHandleRect: (r) => reported = r));
      await settle(tester);
      expect(endBtn, findsNothing);
      final r = tester.getRect(handle);
      expect(r.width, greaterThanOrEqualTo(48));
      expect(r.height, 64);
      expect(landscape.width - r.right, greaterThanOrEqualTo(16));
      expect((r.center.dy - landscape.height / 2).abs(), lessThan(2));
      expect(reported, isNotNull); // 交給 Android 設返回手勢排除區

      await tester.tap(handle);
      await settle(tester);
      expect(endBtn, findsOneWidget);
      expect(find.bySemanticsLabel('收起工具列'), findsOneWidget);
      // 展開的把手不能也是 ✕（會跟旁邊的「結束連線」混淆）：✕ 只有結束連線那一顆，把手是往邊緣的箭頭。
      expect(find.byIcon(Icons.close_rounded), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      await tester.tap(handle);
      await settle(tester);
      expect(endBtn, findsNothing);
    });

    testWidgets('自動收起：5 秒後收起；開著報讀時不收', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput()));
      await settle(tester);
      await tester.tap(handle);
      await settle(tester);
      await tester.pump(const Duration(seconds: 6));
      expect(endBtn, findsNothing);

      await tester.pumpWidget(harness(FakeRemoteInput(), a11y: true));
      await settle(tester);
      await tester.tap(handle);
      await settle(tester);
      await tester.pump(const Duration(seconds: 6));
      expect(endBtn, findsOneWidget);
    });

    testWidgets('把手位置可以用選單改（拖曳的替代方式）', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), a11y: true));
      await settle(tester);
      await tester.tap(handle);
      await settle(tester);
      await tester.tap(find.byTooltip('更多'));
      await settle(tester);
      await tester.tap(find.text('把手位置'));
      await settle(tester);
      await tester.tap(find.text('左側・上'));
      await settle(tester);
      final r = tester.getRect(handle);
      expect(r.left, greaterThanOrEqualTo(16));
      expect(r.center.dx, lessThan(landscape.width / 2));
      expect(r.center.dy, lessThan(landscape.height / 2));
    });

    testWidgets('橫式 852×393：手機沒接鍵盤時鍵盤列預設收起，遠端畫面至少佔 60% 高', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: true));
      await settle(tester);
      expect(_shell.currentState!.showKeys, isFalse);
      final h = tester.getSize(find.bySemanticsLabel('Studio MacBook 的遠端畫面')).height;
      expect(h, greaterThanOrEqualTo(landscape.height * 0.6));
    });

    testWidgets('鍵盤列直式、橫式各記各的', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: true));
      await settle(tester);
      expect(_shell.currentState!.showKeys, isTrue);
      setSize(tester, landscape);
      await settle(tester);
      expect(_shell.currentState!.showKeys, isFalse);
      _shell.currentState!.toggleKeys();
      await settle(tester);
      expect(_shell.currentState!.showKeys, isTrue);
      setSize(tester, portrait);
      await settle(tester);
      expect(_shell.currentState!.showKeys, isTrue);
    });

    testWidgets('把手可以上下拖', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput()));
      await settle(tester);
      final before = tester.getCenter(handle).dy;
      await tester.drag(handle, const Offset(0, 80));
      await settle(tester);
      expect(tester.getCenter(handle).dy, greaterThan(before + 40)); // 80 扣掉觸控起拖距離
    });

    testWidgets('返回鍵：先收工具列，再收鍵盤列，最後才結束連線', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      var ended = 0;
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true, a11y: true, onEnd: () => ended++));
      await settle(tester);
      await tester.tap(handle);
      await settle(tester);
      await tester.tap(find.byTooltip('鍵盤')); // 橫式預設收起，自己打開
      await settle(tester);
      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await settle(tester);
      }

      await back();
      expect(endBtn, findsNothing);
      expect(_shell.currentState!.showKeys, isTrue);
      await back();
      expect(_shell.currentState!.showKeys, isFalse);
      expect(ended, 0);
      await back();
      expect(ended, 1);
      expect(input.log.sublist(input.log.length - 4), ['↑ControlLeft', '↑AltLeft', '↑ShiftLeft', '↑MetaLeft']);
    });
  });

  group('鍵盤列（§3.7、補充 §5）', () {
    Future<FakeRemoteInput> open(WidgetTester tester, {HostOs? os = HostOs.windows}) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true, os: os));
      await settle(tester);
      return input;
    }

    Finder mod(String spoken) => find.bySemanticsLabel(spoken);

    testWidgets('修飾鍵「用一次」：Ctrl 再按 Tab → Ctrl↓ Tab↓ Tab↑ Ctrl↑，之後自動放開', (tester) async {
      final input = await open(tester);
      final ctrl = mod('Control');
      expect(tester.getSemantics(ctrl).value, '未按下');
      await tester.tap(find.text('Ctrl'));
      await tester.pump();
      expect(tester.getSemantics(ctrl).value, '下一個鍵套用');
      await tester.tap(find.text('Tab'));
      await tester.pump();
      expect(input.log, ['↓ControlLeft{ctrl}', '↓Tab{ctrl}', '↑Tab{ctrl}', '↑ControlLeft']);
      expect(tester.getSemantics(ctrl).value, '未按下');
    });

    testWidgets('長按鎖住：連按兩個鍵都帶 Ctrl；鎖住時點一下解除', (tester) async {
      final input = await open(tester);
      await tester.longPress(find.text('Ctrl'));
      await tester.pump();
      expect(tester.getSemantics(mod('Control')).value, '已鎖住');
      await tester.tap(find.text('Esc'));
      await tester.tap(find.text('Esc'));
      await tester.pump();
      expect(input.strokes.where((k) => k.code == 'Escape' && k.down).every((k) => k.mods.contains(Mod.ctrl)), isTrue);
      expect(input.strokes.where((k) => k.code == 'Escape' && k.down).length, 2);
      await tester.tap(find.text('Ctrl'));
      await tester.pump();
      expect(tester.getSemantics(mod('Control')).value, '未按下');
    });

    testWidgets('打字框送純文字，不套修飾鍵；修飾鍵開著時有提示', (tester) async {
      final input = await open(tester);
      await tester.tap(find.text('Ctrl'));
      await tester.pump();
      expect(find.text('修飾鍵只套用在鍵盤列上的按鍵；打字框送出的是純文字。'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '你好 abc');
      await tester.tap(find.byTooltip('送出文字'));
      await tester.pump();
      expect(input.texts, ['你好 abc']);
      expect(input.strokes, isEmpty);
    });

    testWidgets('符號鍵有報讀名稱', (tester) async {
      await open(tester);
      expect(find.bySemanticsLabel('上方向鍵'), findsOneWidget);
      expect(find.bySemanticsLabel('退格鍵'), findsOneWidget);
    });

    testWidgets('遠端是 Mac：隱藏 Insert、PrtSc、Ctrl+Alt+Del；修飾鍵顯示 ⌘', (tester) async {
      await open(tester, os: HostOs.macos);
      final more = find.widgetWithText(ActionChip, '更多鍵');
      expect(tester.getSemantics(more), isSemantics(hasExpandedState: true, isExpanded: false));
      await tester.ensureVisible(find.text('更多鍵'));
      await tester.tap(find.text('更多鍵'));
      await settle(tester);
      // 展開開關用箭頭＋expanded 語意，不是打勾的「已選取」
      expect(tester.getSemantics(more), isSemantics(hasExpandedState: true, isExpanded: true));
      expect(find.byIcon(Icons.expand_less_rounded), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Ins'), findsNothing);
      expect(find.text('PrtSc'), findsNothing);
      expect(find.text('Ctrl+Alt+Del'), findsNothing);
      expect(find.text('⌘'), findsOneWidget);
      expect(find.bySemanticsLabel('Command'), findsOneWidget);
    });

    testWidgets('不知道作業系統：其他鍵都在，Ctrl+Alt+Del 不顯示', (tester) async {
      await open(tester, os: null);
      await tester.ensureVisible(find.text('更多鍵'));
      await tester.tap(find.text('更多鍵'));
      await settle(tester);
      expect(find.text('Ins'), findsOneWidget);
      expect(find.text('Ctrl+Alt+Del'), findsNothing);
    });

    testWidgets('Ctrl+Alt+Del（Windows）：點一下只提示，長按到圓圈填滿才送', (tester) async {
      final input = await open(tester);
      await tester.ensureVisible(find.text('更多鍵'));
      await tester.tap(find.text('更多鍵'));
      await settle(tester);
      final cad = find.text('Ctrl+Alt+Del');
      await tester.ensureVisible(cad);
      await settle(tester);
      await tester.tap(cad);
      await settle(tester);
      expect(input.strokes, isEmpty);
      expect(find.text('長按到圓圈填滿才會送出'), findsOneWidget);

      final g = await tester.startGesture(tester.getCenter(cad));
      await tester.pump(const Duration(milliseconds: 100)); // 動畫從第一個畫格開始計時
      await tester.pump(const Duration(milliseconds: 500));
      expect(input.strokes, isEmpty);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      await g.up();
      await settle(tester);
      final del = input.strokes.firstWhere((k) => k.code == 'Delete' && k.down);
      expect(del.toJson(), [1, 'Delete', true, true, false, false]);
    });

    testWidgets('Fn 展開 F1–F12', (tester) async {
      final input = await open(tester);
      await tester.ensureVisible(find.text('Fn'));
      await tester.tap(find.text('Fn'));
      await settle(tester);
      await tester.ensureVisible(find.text('F5'));
      await tester.tap(find.text('F5'));
      await tester.pump();
      expect(input.log, ['↓F5', '↑F5']);
    });
  });

  group('防止遠端卡鍵（補充 §5-2）', () {
    testWidgets('送到一半 App 進背景：最後一定是四個修飾鍵放開', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true));
      await settle(tester);
      await tester.longPress(find.text('Shift'));
      await tester.tap(find.text('Tab'));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(input.log.sublist(input.log.length - 4), ['↑ControlLeft', '↑AltLeft', '↑ShiftLeft', '↑MetaLeft']);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('重新整理之前先放開修飾鍵', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input));
      await settle(tester);
      await tester.tap(find.byTooltip('重新整理'));
      await tester.pump();
      expect(input.log, ['↑ControlLeft', '↑AltLeft', '↑ShiftLeft', '↑MetaLeft']);
    });
  });

  group('實際畫面：直／橫 × 淺深 × 字級 2x 沒有溢位', () {
    for (final (name, size) in [('portrait', portrait), ('landscape', landscape), ('tablet', const Size(1180, 820))]) {
      for (final b in Brightness.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$name ${b.name} ${scale}x', (tester) async {
            setSize(tester, size);
            addTearDown(tester.view.reset);
            await tester.pumpWidget(harness(FakeRemoteInput(), keys: true, b: b, scale: scale, a11y: true));
            await settle(tester);
            if (size.width > size.height) {
              await tester.tap(handle);
              await settle(tester);
              await tester.tap(find.byTooltip('鍵盤')); // 橫式預設收起；截圖要看鍵盤列開著的樣子
              await settle(tester);
            }
            await tester.ensureVisible(find.text('更多鍵'));
            await tester.tap(find.text('更多鍵'));
            await settle(tester);
            expect(tester.takeException(), isNull);
            await saveShot(tester, '${name}_${b.name}_${scale}x');
          });
        }
      }
    }

    for (final desk in Desk.values) {
      testWidgets('把手在${desk.name}桌面上', (tester) async {
        setSize(tester, landscape);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(harness(FakeRemoteInput(), desk: desk));
        await settle(tester);
        await saveShot(tester, 'handle_${desk.name}');
      });
    }
  });
}
