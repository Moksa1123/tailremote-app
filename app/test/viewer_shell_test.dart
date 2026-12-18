// SPDX-License-Identifier: AGPL-3.0-only
// 第三階段：連線畫面外殼與鍵盤列（介面規劃書 §3.6、§3.7；第三階段補充 §3、§5）。
// 用假的遠端畫面（程式畫的桌面）與假的遠端輸入（記錄送出的按鍵），不需要真的 WebView。
// 設定 REMOGATE_SPECIMEN_DIR 時把實際畫面存成圖（不放進 git）。
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/src/mouse_settings.dart';
import 'package:remogate/src/remote_input.dart';
import 'package:remogate/src/remote_keys.dart';
import 'package:remogate/src/ui/app_theme.dart';
import 'package:remogate/src/ui/key_pill.dart';
import 'package:remogate/src/ui/locale.dart';
import 'package:remogate/src/ui/tokens.dart';
import 'package:remogate/src/ui/unlock_flow.dart';
import 'package:remogate/src/ui/viewer_shell.dart';
import 'package:remogate/src/unlock.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'unlock_test.dart' show FakeSecretStore;

class FakeRemoteInput implements RemoteInput {
  final strokes = <KeyStroke>[];
  final texts = <String>[];

  /// 文字與按鍵混在一起的先後順序（例如「先送字、再按 Enter」）。
  final order = <String>[];

  @override
  Future<bool> keys(List<KeyStroke> s) async {
    strokes.addAll(s);
    order.addAll(s.map((k) => k.toString()));
    return true;
  }

  @override
  Future<bool> text(String t) async {
    await Future<void>.delayed(const Duration(milliseconds: 20)); // 模擬 runJavaScript 比較慢：Enter 也不能搶先
    texts.add(t);
    order.add('text:$t');
    return true;
  }

  final styles = <String?>[];

  @override
  Future<bool> style(String? css) async {
    styles.add(css);
    return true;
  }

  final configs = <({bool pan, bool hint})>[];
  final taps = <bool>[];
  Map<String, String> aria = const {};
  int releasedGestures = 0;

  @override
  Future<bool> config({required bool pan, bool tapAtFinger = true, required bool zoomHintShown, Map<String, String> aria = const {}}) async {
    taps.add(tapAtFinger);
    configs.add((pan: pan, hint: zoomHintShown));
    this.aria = aria;
    return true;
  }

  @override
  Future<bool> releaseGesture() async {
    releasedGestures++;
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
  VoidCallback? onShortcuts,
  ValueChanged<Rect?>? onHandleRect,
  EdgeInsets gesture = EdgeInsets.zero,
  EdgeInsets viewPadding = EdgeInsets.zero,
  MouseSettings? mouse,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: appLocale,
  supportedLocales: const [appLocale],
  localizationsDelegates: appLocalizationsDelegates,
  theme: buildAppTheme(b),
  builder: (context, child) => RepaintBoundary(
    key: _shot,
    child: MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(scale),
        accessibleNavigation: a11y,
        systemGestureInsets: gesture,
        viewPadding: viewPadding,
        padding: viewPadding,
      ),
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
    onShortcuts: onShortcuts ?? () {},
    onHandleRect: onHandleRect,
    mouseSettings: mouse ?? MouseSettings(),
    overlays: const [DockPreview()],
  ),
);

/// 假畫面上的滑鼠盤示意：照外殼算出的位置與大小畫出（真的滑鼠盤在 WebView 裡，由注入的 CSS 擺放）。
class DockPreview extends StatelessWidget {
  const DockPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final d = _shell.currentState?.dock;
    if (d == null) return const SizedBox.shrink();
    final (w, h) = d.extent;
    final k = d.large ? 56.0 : 48.0;
    Widget key(String label, double kw, double kh) => Container(
      width: kw,
      height: kh,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: const Color(0x1FFFFFFF), borderRadius: BorderRadius.circular(12)),
      child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w600)),
    );
    final long = d.vertical ? k : (d.large ? 84.0 : 72.0);
    final wheel = Container(
      width: k,
      height: d.vertical ? (d.large ? 104.0 : 88.0) : k,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xB8FFFFFF), width: 1.5),
        color: const Color(0x1FFFFFFF),
      ),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < (d.vertical ? 9 : 5); i++)
              Container(width: k * .6, height: 2, margin: const EdgeInsets.symmetric(vertical: 2.5), color: const Color(0xD9FFFFFF)),
          ],
        ),
      ),
    );
    final children = [key('左鍵', long, k), const SizedBox(width: 4, height: 4), wheel, const SizedBox(width: 4, height: 4), key('右鍵', long, k)];
    return Positioned(
      right: d.vertical ? d.right : 0,
      left: d.vertical ? null : 0,
      bottom: d.bottom,
      child: IgnorePointer(
        child: SizedBox(
          width: d.vertical ? w : null,
          child: Center(
            child: Container(
              key: const Key('dock-preview'),
              width: w,
              height: h,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: const Color(0xDB18181C), borderRadius: BorderRadius.circular(16)),
              child: d.vertical ? Column(children: children) : Row(children: children),
            ),
          ),
        ),
      ),
    );
  }
}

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
final pill = find.bySemanticsLabel('鍵盤列');
final remote = find.bySemanticsLabel('Studio MacBook 的遠端畫面');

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
      // 右側下方有直排滑鼠盤：把手預設靠上（20%），不蓋到滑鼠盤。
      expect((r.center.dy - landscape.height * 0.2).abs(), lessThan(2));
      final d = _shell.currentState!.dock!;
      expect(r.bottom, lessThanOrEqualTo(landscape.height - d.bottom - d.extent.$2));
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

    testWidgets('直式手機：底部只有一條 48dp pill，遠端至少 75% 高', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: true));
      await settle(tester);
      final bar = tester.getRect(pill);
      expect(bar.height, 48);
      expect(portrait.height - bar.bottom, lessThanOrEqualTo(Space.xs + 0.5)); // 只剩下方 4dp 間距（＋安全區）
      expect(tester.getSize(remote).height, greaterThanOrEqualTo(portrait.height * 0.75));
      expect(find.byType(TextField), findsNothing); // 打字框按 ⌨ 才出現
    });

    testWidgets('橫式手機：pill 直的放在左側黑邊，遠端畫面全高', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: true));
      await settle(tester);
      expect(_shell.currentState!.showKeys, isTrue); // 直的 pill 不佔高度，所以橫式也預設打開
      final bar = tester.getRect(pill);
      expect(bar.width, 56);
      expect(bar.left, lessThan(16));
      final r = tester.getRect(remote);
      expect(r.height, landscape.height);
      expect(r.left, greaterThanOrEqualTo(bar.right));
      // 16:9 的遠端放得下：剩下的寬 ÷ 高 ≥ 16/9
      expect(r.width / r.height, greaterThanOrEqualTo(16 / 9));
    });

    testWidgets('橫式左側有鏡頭挖孔與返回手勢區：直的 pill 內縮避開', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        harness(FakeRemoteInput(), keys: true, gesture: const EdgeInsets.only(left: 30), viewPadding: const EdgeInsets.only(left: 44)),
      );
      await settle(tester);
      final bar = tester.getRect(pill);
      expect(bar.left, greaterThanOrEqualTo(44)); // max(手勢 30, 挖孔 44)
    });

    testWidgets('橫式放不下直的 pill（遠端會被擠小）：退回底部橫的 pill', (tester) async {
      const narrow = Size(680, 393); // (680 − 56 − 8) ÷ 393 < 16/9
      setSize(tester, narrow);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: true));
      await settle(tester);
      final bar = tester.getRect(pill);
      expect(bar.height, 48);
      expect(bar.top, greaterThan(narrow.height / 2));
      expect(tester.getSize(remote).height, greaterThanOrEqualTo(narrow.height * 0.6));
    });

    testWidgets('橫式按 ⌨：pill 收起，只留打字框那一行；收起鍵盤後 pill 回來', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: true));
      await settle(tester);
      await tester.tap(find.byTooltip('打字'));
      await settle(tester);
      expect(pill, findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      await tester.tap(find.byTooltip('收起鍵盤'));
      await settle(tester);
      expect(find.byType(TextField), findsNothing);
      expect(tester.getRect(pill).width, 56);
    });

    testWidgets('晚一點才偵測到實體鍵盤：直式、橫式都跟著收起（使用者沒切過時）', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: true));
      await settle(tester);
      expect(_shell.currentState!.showKeys, isTrue);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: false)); // hasKeyboard 非同步回來是 true
      await settle(tester);
      expect(_shell.currentState!.showKeys, isFalse);
      setSize(tester, landscape);
      await settle(tester);
      expect(_shell.currentState!.showKeys, isFalse);
    });

    testWidgets('鍵盤列直式、橫式各記各的', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: true));
      await settle(tester);
      expect(_shell.currentState!.showKeys, isTrue);
      setSize(tester, landscape);
      await settle(tester);
      expect(_shell.currentState!.showKeys, isTrue);
      _shell.currentState!.toggleKeys();
      await settle(tester);
      expect(_shell.currentState!.showKeys, isFalse);
      setSize(tester, portrait);
      await settle(tester);
      expect(_shell.currentState!.showKeys, isTrue);
      setSize(tester, landscape);
      await settle(tester);
      expect(_shell.currentState!.showKeys, isFalse);
    });

    testWidgets('平板：維持原本的鍵盤列；橫式大鍵盤列預設收起', (tester) async {
      setSize(tester, const Size(820, 1180));
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(FakeRemoteInput(), keys: true));
      await settle(tester);
      expect(pill, findsOneWidget); // 鍵盤列的語意名稱也是「鍵盤列」
      expect(find.text('Fn'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget); // 平板打字框常駐
      setSize(tester, const Size(1180, 820));
      await settle(tester);
      expect(_shell.currentState!.showKeys, isFalse);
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

    testWidgets('返回鍵：工具列 → 打字框 → 方向盤 → 鍵盤列 → 結束連線', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      var ended = 0;
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true, a11y: true, onEnd: () => ended++));
      await settle(tester);
      _shell.currentState!.toggleDpad();
      await settle(tester);
      await tester.tap(find.byTooltip('打字'));
      await settle(tester);
      await tester.tap(handle);
      await settle(tester);
      Future<void> back() async {
        await tester.binding.handlePopRoute();
        await settle(tester);
      }

      final s = _shell.currentState!;
      await back();
      expect(endBtn, findsNothing);
      expect(s.typing, isTrue);
      await back();
      expect(s.typing, isFalse);
      expect(s.dpadOpen, isTrue);
      await back();
      expect(s.dpadOpen, isFalse);
      expect(s.showKeys, isTrue);
      await back();
      expect(s.showKeys, isFalse);
      expect(ended, 0);
      await back();
      expect(ended, 1);
      expect(input.log.sublist(input.log.length - 4), ['↑ControlLeft', '↑AltLeft', '↑ShiftLeft', '↑MetaLeft']);
    });
  });

  group('手機鍵盤 pill（補充 §7）', () {
    Future<FakeRemoteInput> open(WidgetTester tester, {HostOs? os = HostOs.windows, VoidCallback? onShortcuts}) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true, os: os, onShortcuts: onShortcuts));
      await settle(tester);
      return input;
    }

    Finder mod(String spoken) => find.bySemanticsLabel(spoken);

    testWidgets('修飾鍵「用一次」：Ctrl 再按 Tab → Ctrl↓ Tab↓ Tab↑ Ctrl↑，之後自動放開', (tester) async {
      final input = await open(tester);
      final ctrl = mod('Control');
      expect(tester.getSemantics(ctrl).value, '未按下');
      await tester.tap(find.text('Ctrl'));
      await tester.pump(); // 第一下立刻生效，不等 300ms
      expect(tester.getSemantics(ctrl).value, '下一個鍵套用');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Tab'));
      await tester.pump();
      expect(input.log, ['↓ControlLeft{ctrl}', '↓Tab{ctrl}', '↑Tab{ctrl}', '↑ControlLeft']);
      expect(tester.getSemantics(ctrl).value, '未按下');
    });

    testWidgets('300ms 內點第二下＝鎖住：連按兩個鍵都帶 Ctrl；鎖住時點一下解除', (tester) async {
      final input = await open(tester);
      await tester.tap(find.text('Ctrl'));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.text('Ctrl'));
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

    testWidgets('隔超過 300ms 再點＝取消（不是鎖住）', (tester) async {
      await open(tester);
      await tester.tap(find.text('Ctrl'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Ctrl'));
      await tester.pump();
      expect(tester.getSemantics(mod('Control')).value, '未按下');
    });

    testWidgets('長按 Ctrl 開快捷鍵面板；報讀提示寫「快捷鍵」，自訂動作可以鎖住', (tester) async {
      var opened = 0;
      await open(tester, onShortcuts: () => opened++);
      await tester.longPress(find.text('Ctrl'));
      await tester.pump();
      expect(opened, 1);
      final node = tester.getSemantics(mod('Control'));
      expect(node.value, '未按下');
      expect(node.hintOverrides?.onLongPressHint, '快捷鍵');
      // 報讀的「鎖住」自訂動作
      final id = node.getSemanticsData().customSemanticsActionIds!.firstWhere((i) => CustomSemanticsAction.getAction(i)?.label == '鎖住');
      node.owner!.performAction(node.id, SemanticsAction.customAction, id);
      await tester.pump();
      expect(tester.getSemantics(mod('Control')).value, '已鎖住');
    });

    testWidgets('⌨ 打字框送純文字，不套修飾鍵；修飾鍵開著時有提示', (tester) async {
      final input = await open(tester);
      await tester.tap(find.text('Ctrl'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byTooltip('打字'));
      await settle(tester);
      expect(find.text('修飾鍵只套用在鍵盤列上的按鍵；打字框送出的是純文字。'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '你好 abc');
      await tester.tap(find.byTooltip('送出文字'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(input.texts, ['你好 abc']);
      expect(input.strokes, isEmpty);
    });

    testWidgets('直式打字（§9.2-A/B）：頂列收起，畫面上只剩一顆鍵盤鈕，按它收起後頂列回來', (tester) async {
      await open(tester);
      expect(find.text('結束連線'), findsOneWidget);
      await tester.tap(find.byTooltip('打字'));
      await settle(tester);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('結束連線'), findsNothing); // 頂列收起
      expect(find.byIcon(Icons.keyboard_rounded), findsNothing); // 頂列那顆跟著不見
      expect(find.byTooltip('收起鍵盤'), findsOneWidget); // 打字框左邊不再多一顆
      await saveShot(tester, 'typing_portrait');
      await tester.tap(find.byTooltip('收起鍵盤'));
      await settle(tester);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('結束連線'), findsOneWidget);
    });

    testWidgets('直式打字：系統返回把鍵盤收掉，打字框和頂列跟著復原（不卡在半開）', (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('打字'));
      await settle(tester);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300 * 2.625);
      await settle(tester);
      tester.view.resetViewInsets();
      await settle(tester);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('結束連線'), findsOneWidget);
    });

    testWidgets('↵（§9.2-D）：沒字只按 Enter；有字先送字再按 Enter，順序不會反', (tester) async {
      final input = await open(tester);
      await tester.tap(find.byTooltip('打字'));
      await settle(tester);
      await tester.tap(find.byTooltip('Enter（有文字會先送出）'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(input.order, ['↓Enter', '↑Enter']);
      input.order.clear();
      await tester.enterText(find.byType(TextField), 'ls');
      await tester.tap(find.byTooltip('Enter（有文字會先送出）'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(input.order, ['text:ls', '↓Enter', '↑Enter']);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
      // 送出（手機鍵盤的送出鍵也一樣）：只送字、不按 Enter；空的不送
      input.order.clear();
      await tester.tap(find.byTooltip('送出文字'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(input.order, isEmpty);
      await tester.enterText(find.byType(TextField), 'abc');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pump(const Duration(milliseconds: 50));
      expect(input.order, ['text:abc']);
    });

    for (final os in [HostOs.macos, HostOs.windows]) {
      testWidgets('窄手機 320dp、字級 1.3、${os.name}：pill 與打字框不溢出，送出鈕完整在畫面內', (tester) async {
        setSize(tester, const Size(320, 690));
        addTearDown(tester.view.reset);
        await tester.pumpWidget(harness(FakeRemoteInput(), keys: true, os: os, scale: 1.3));
        await settle(tester);
        if (os == HostOs.macos) {
          expect(find.text('⌘'), findsNothing); // pill 不放符號（北鼻）
          expect(find.text('Cmd'), findsOneWidget);
          expect(find.text('Ctrl'), findsOneWidget);
          expect(find.text('Opt'), findsOneWidget);
        }
        await tester.tap(find.byTooltip('打字'));
        await settle(tester);
        expect(tester.takeException(), isNull);
        final send = tester.getRect(find.byTooltip('送出文字'));
        expect(send.right, lessThanOrEqualTo(320 - Space.xs));
        expect(tester.getRect(pill).height, KeyPill.barHeight);
        await saveShot(tester, 'typing_320_${os.name}');
      });
    }

    group('方向盤', () {
      Finder up() => find.bySemanticsLabel('上方向鍵');
      int ups(FakeRemoteInput i) => i.strokes.where((k) => k.code == 'ArrowUp' && k.down).length;

      Future<FakeRemoteInput> pad(WidgetTester tester) async {
        final input = await open(tester);
        await tester.tap(find.byTooltip('方向鍵'));
        await settle(tester);
        return input;
      }

      testWidgets('有報讀名稱；預設在遠端畫面下方的黑邊', (tester) async {
        await pad(tester);
        expect(up(), findsOneWidget);
        expect(find.bySemanticsLabel('退格鍵'), findsOneWidget);
        final stage = tester.getRect(remote);
        final videoBottom = stage.center.dy + stage.width / (16 / 9) / 2;
        expect(tester.getRect(find.bySemanticsLabel('方向鍵')).top, greaterThanOrEqualTo(videoBottom));
      });

      testWidgets('按住連發、放開就停；每一下都是完整的按下＋放開', (tester) async {
        final input = await pad(tester);
        final g = await tester.startGesture(tester.getCenter(up()));
        await tester.pump(const Duration(milliseconds: 150));
        expect(ups(input), 1);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 200));
        final held = ups(input);
        expect(held, greaterThan(2));
        await g.up();
        await tester.pump(const Duration(milliseconds: 500));
        expect(ups(input), held);
        expect(input.log.where((e) => e.contains('ArrowUp')).toList(), [
          for (var i = 0; i < held; i++) ...['↓ArrowUp', '↑ArrowUp'],
        ]);
      });

      testWidgets('手指移出按鍵範圍就停', (tester) async {
        final input = await pad(tester);
        final g = await tester.startGesture(tester.getCenter(up()));
        await tester.pump(const Duration(milliseconds: 600));
        await g.moveBy(const Offset(0, -80));
        await tester.pump();
        final n = ups(input);
        await tester.pump(const Duration(milliseconds: 500));
        expect(ups(input), n);
        await g.up();
      });

      testWidgets('App 進背景就停', (tester) async {
        final input = await pad(tester);
        final g = await tester.startGesture(tester.getCenter(up()));
        await tester.pump(const Duration(milliseconds: 600));
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        final n = ups(input);
        await tester.pump(const Duration(milliseconds: 500));
        expect(ups(input), n);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await g.up();
      });

      testWidgets('旋轉就停', (tester) async {
        final input = await pad(tester);
        final g = await tester.startGesture(tester.getCenter(up()));
        await tester.pump(const Duration(milliseconds: 600));
        setSize(tester, landscape);
        await tester.pump();
        final n = ups(input);
        await tester.pump(const Duration(milliseconds: 500));
        expect(ups(input), n);
        await g.up();
      });

      testWidgets('關閉方向盤就停', (tester) async {
        final input = await pad(tester);
        final g = await tester.startGesture(tester.getCenter(up()));
        await tester.pump(const Duration(milliseconds: 600));
        _shell.currentState!.toggleDpad();
        await tester.pump();
        final n = ups(input);
        await tester.pump(const Duration(milliseconds: 500));
        expect(ups(input), n);
        expect(_shell.currentState!.dpadOpen, isFalse);
        await g.up();
      });

      testWidgets('位置選單（拖曳的替代方式）與拖曳', (tester) async {
        await pad(tester);
        final box = find.bySemanticsLabel('方向鍵');
        await tester.tap(find.byTooltip('方向鍵位置'));
        await settle(tester);
        await tester.tap(find.text('左上'));
        await settle(tester);
        final stage = tester.getRect(remote);
        expect(tester.getRect(box).left - stage.left, lessThan(20));
        expect(tester.getRect(box).top - stage.top, lessThan(20));
        final before = tester.getRect(box).left;
        await tester.drag(find.bySemanticsLabel('拖曳移動方向鍵'), const Offset(100, 0));
        await settle(tester);
        expect(tester.getRect(box).left, greaterThan(before + 50));
      });
    });

    group('⋯ 更多鍵', () {
      Future<FakeRemoteInput> more(WidgetTester tester, {HostOs? os = HostOs.windows, VoidCallback? onShortcuts}) async {
        final input = await open(tester, os: os, onShortcuts: onShortcuts);
        await tester.tap(find.byTooltip('更多鍵'));
        await settle(tester);
        return input;
      }

      testWidgets('遠端是 Mac：隱藏 Insert、PrtSc、Ctrl+Alt+Del；修飾鍵顯示 ⌘', (tester) async {
        await more(tester, os: HostOs.macos);
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Ins'), findsNothing);
        expect(find.text('PrtSc'), findsNothing);
        expect(find.text('Ctrl+Alt+Del'), findsNothing);
        expect(find.text('⌘'), findsWidgets);
        expect(find.bySemanticsLabel('Command'), findsWidgets);
      });

      testWidgets('不知道作業系統：其他鍵都在，Ctrl+Alt+Del 不顯示', (tester) async {
        await more(tester, os: null);
        expect(find.text('Ins'), findsOneWidget);
        expect(find.text('Ctrl+Alt+Del'), findsNothing);
      });

      testWidgets('F5；面板裡的修飾鍵可以組合（Alt+F4）', (tester) async {
        final input = await more(tester);
        await tester.tap(find.text('F5'));
        await tester.pump();
        expect(input.log, ['↓F5', '↑F5']);
        input.strokes.clear();
        await tester.tap(find.text('Alt').last);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.tap(find.text('F4'));
        await tester.pump();
        expect(input.log, ['↓AltLeft{alt}', '↓F4{alt}', '↑F4{alt}', '↑AltLeft']);
      });

      testWidgets('Ctrl+Alt+Del（Windows）：點一下只提示，長按到圓圈填滿才送', (tester) async {
        final input = await more(tester);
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

      testWidgets('「更多快捷鍵…」開快捷鍵面板（長按 Ctrl 的同一個面板）', (tester) async {
        var opened = 0;
        await more(tester, onShortcuts: () => opened++);
        final entry = find.text('更多快捷鍵…');
        await tester.ensureVisible(entry);
        await settle(tester);
        await tester.tap(entry);
        await settle(tester);
        expect(opened, 1);
      });
    });

    testWidgets('平板鍵盤列：Fn 展開 F1–F12；更多鍵是展開開關（箭頭＋expanded 語意）', (tester) async {
      setSize(tester, const Size(820, 1180));
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true));
      await settle(tester);
      final more = find.widgetWithText(ActionChip, '更多鍵');
      expect(tester.getSemantics(more), isSemantics(hasExpandedState: true, isExpanded: false));
      await tester.ensureVisible(find.text('更多鍵'));
      await tester.tap(find.text('更多鍵'));
      await settle(tester);
      expect(tester.getSemantics(more), isSemantics(hasExpandedState: true, isExpanded: true));
      await tester.ensureVisible(find.text('Fn'));
      await tester.tap(find.text('Fn'));
      await settle(tester);
      await tester.ensureVisible(find.text('F5'));
      await tester.tap(find.text('F5'));
      await tester.pump();
      expect(input.log, ['↓F5', '↑F5']);
    });
  });

  group('滑鼠與觸控（第一期）', () {
    testWidgets('直式手機：滑鼠盤橫排放底部中間，方向盤預設在它上面', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true));
      await settle(tester);
      final d = _shell.currentState!.dock!;
      expect(d.vertical, isFalse);
      expect(d.extent.$2, 56); // 48 的鍵＋上下各 4
      final css = input.styles.last!;
      expect(css, contains('flex-direction:row'));
      expect(css, contains('#mouseDock[hidden]{display:none!important}')); // 檢視器自己藏起來時不硬顯示
      expect(css, contains('content:"左鍵"'));
      expect(css, isNot(contains('#touchCursor'))); // 游標標準大小不注入
      expect(input.configs.last, (pan: true, hint: false));
      expect(input.aria['wheel'], startsWith('滾輪')); // 報讀念中文
      expect(css, contains('.wheelRidges{display:block')); // 滾輪看得出是滾輪
      expect(css, isNot(contains('96,165,250'))); // 按住是反白，不用藍色
      await saveShot(tester, 'mouse_portrait_default'); // 預設什麼都不開

      final dock = tester.getRect(find.byKey(const Key('dock-preview')));
      // 放大提示浮在滑鼠盤上方（下面還有鍵盤 pill）。
      expect(portrait.height - _shell.currentState!.snackMargin().bottom, lessThanOrEqualTo(dock.top));

      await tester.tap(find.byTooltip('方向鍵'));
      await settle(tester);
      final pad = tester.getRect(find.byType(DirectionPad));
      expect(pad.overlaps(dock), isFalse);
      expect(tester.takeException(), isNull);
      await saveShot(tester, 'mouse_portrait');
    });

    testWidgets('橫式手機：滑鼠盤直排放右側，跟把手同一條邊線，方向盤放左下', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true));
      await settle(tester);
      final d = _shell.currentState!.dock!;
      expect(d.vertical, isTrue);
      expect(d.right, 16);
      expect(input.styles.last, contains('right:16.0px'));
      await saveShot(tester, 'mouse_landscape_default'); // 預設什麼都不開
      final h = tester.getRect(handle);
      final dock = tester.getRect(find.byKey(const Key('dock-preview')));
      expect(h.overlaps(dock), isFalse);
      expect(dock.right, closeTo(h.right, 0.5));
      await tester.tap(find.byTooltip('方向鍵'));
      await settle(tester);
      expect(tester.getRect(find.byType(DirectionPad)).overlaps(dock), isFalse);
      await saveShot(tester, 'mouse_landscape');
    });

    testWidgets('設定改了馬上生效：大、游標特大、原樣、關掉雙指平移', (tester) async {
      setSize(tester, landscape);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      final mouse = MouseSettings();
      await tester.pumpWidget(harness(input, mouse: mouse));
      await settle(tester);

      mouse.setSize(MouseDockSize.large);
      mouse.setCursor(CursorSize.xlarge);
      await settle(tester);
      expect(_shell.currentState!.dock!.large, isTrue);
      expect(input.styles.last, contains('height:56.0px'));
      expect(input.styles.last, contains('#touchCursor svg{scale:2.20!important}'));
      await saveShot(tester, 'mouse_landscape_large');

      mouse.setDock(MouseDockStyle.original);
      mouse.setTwoFingerPan(false);
      await settle(tester);
      expect(_shell.currentState!.dock, isNull);
      expect(input.styles.last, isNot(contains('#mouseDock'))); // 只剩游標
      expect(input.configs.last.pan, isFalse);
      final h = tester.getRect(handle);
      expect((h.center.dy - landscape.height / 2).abs(), lessThan(2)); // 沒有滑鼠盤：把手回到中間

      mouse.reset();
      await settle(tester);
      expect(input.styles.last, contains('#mouseDock'));
      expect(input.styles.last, isNot(contains('#touchCursor')));
    });

    testWidgets('樣式沒變就不重送', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input));
      await settle(tester);
      expect(input.styles.length, 1);
      _shell.currentState!.toggleKeys(); // 重建好幾次
      await settle(tester);
      _shell.currentState!.toggleKeys();
      await settle(tester);
      expect(input.styles.length, 1);
      expect(input.configs.length, 1);
    });

    testWidgets('平板不改滑鼠盤', (tester) async {
      setSize(tester, const Size(1180, 820));
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input));
      await settle(tester);
      expect(_shell.currentState!.dock, isNull);
      expect(input.styles, isEmpty); // 標準游標＋平板：什麼都不注入
      expect(input.configs, isNotEmpty); // 雙指平移照樣設定
    });

    testWidgets('進背景、轉向、重新整理都會收掉雙指平移', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input));
      await settle(tester);
      final n0 = input.releasedGestures;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(input.releasedGestures, greaterThan(n0));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final n1 = input.releasedGestures;
      setSize(tester, landscape);
      await settle(tester);
      expect(input.releasedGestures, greaterThan(n1));
      final n2 = input.releasedGestures;
      await tester.tap(handle);
      await settle(tester);
      await tester.tap(find.byTooltip('重新整理'));
      await tester.pump();
      expect(input.releasedGestures, greaterThan(n2));
    });
  });

  group('一鍵解鎖（補充 §9.6）', () {
    const host = 'https://studio.example.ts.net:7443';
    late FakeSecretStore secrets;
    late UnlockSettings settings;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      resetUnlockCooldown();
      secrets = FakeSecretStore();
      settings = UnlockSettings(secrets: secrets);
      await settings.save(host, 'aB!');
    });

    Future<FakeRemoteInput> open(WidgetTester tester, {HostOs os = HostOs.macos}) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true, os: os));
      await settle(tester);
      return input;
    }

    /// 按「解鎖」；confirm＝面板上按哪一顆（null＝不按，留給測試自己處理）。
    Future<void> unlock(WidgetTester tester, {HostOs os = HostOs.macos, bool? confirm = true, Future<bool> Function()? valid}) async {
      final ctx = _shell.currentContext!;
      runUnlock(ctx, settings: settings, hostId: host, os: os, shell: _shell.currentState!, stillValid: valid ?? () async => true);
      await settle(tester);
      if (confirm == null) return;
      expect(find.text('電腦畫面是登入畫面嗎？'), findsOneWidget);
      await tester.tap(confirm ? find.byKey(const Key('unlock-go')) : find.text('取消'));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
    }

    const wake = ['↓ShiftLeft{shift}', '↑ShiftLeft'];
    const typed = [
      '↓KeyA', '↑KeyA', //
      '↓ShiftLeft{shift}', '↓KeyB{shift}', '↑KeyB{shift}', '↑ShiftLeft',
      '↓ShiftLeft{shift}', '↓Digit1{shift}', '↑Digit1{shift}', '↑ShiftLeft',
      '↓Enter', '↑Enter',
    ];
    const releaseAll = ['↑ControlLeft', '↑AltLeft', '↑ShiftLeft', '↑MetaLeft'];

    testWidgets('兩段式：先只送 Shift 叫醒並問，確認＋驗證後逐鍵送密碼、Enter，最後放開所有鍵；不走文字通道', (tester) async {
      final input = await open(tester);
      await unlock(tester, confirm: null);
      expect(input.log, wake); // 還沒確認：只有叫醒
      expect(secrets.reads, 0); // 也還沒驗證
      await tester.tap(find.byKey(const Key('unlock-go')));
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(input.log, [...wake, ...typed, ...releaseAll]);
      expect(input.texts, isEmpty);
      expect(find.text('已送出密碼'), findsOneWidget);
    });

    testWidgets('面板按取消：只有叫醒的 Shift，不驗證、不送密碼', (tester) async {
      final input = await open(tester);
      await unlock(tester, confirm: false);
      expect(input.log, wake);
      expect(secrets.reads, 0);
    });

    testWidgets('驗證取消或失敗：叫醒之後什麼鍵都不送', (tester) async {
      final input = await open(tester);
      secrets.failWith = const UnlockAuthException();
      await unlock(tester);
      expect(input.log, wake);
      expect(find.text('已取消，沒有送出任何按鍵'), findsOneWidget);
    });

    testWidgets('手機螢幕鎖被拿掉（金鑰作廢）：不送密碼、清掉、說明要先加回螢幕鎖', (tester) async {
      final input = await open(tester);
      secrets.failWith = const UnlockNoScreenLockException();
      await unlock(tester);
      expect(input.log, wake);
      expect(find.textContaining('螢幕鎖被拿掉了'), findsOneWidget);
      expect(await settings.hasPassword(host), isFalse);
    });

    testWidgets('連線畫面不是這台電腦（或 bridge 不在）：連叫醒都不送', (tester) async {
      final input = await open(tester);
      await unlock(tester, confirm: null, valid: () async => false);
      expect(find.text('電腦畫面是登入畫面嗎？'), findsNothing);
      expect(input.log, isEmpty);
      expect(find.text('連線畫面還沒準備好，沒有送出'), findsOneWidget);
    });

    testWidgets('送到一半換頁或斷線：停下，Shift 不會卡住，所有鍵放開', (tester) async {
      final input = await open(tester);
      var checks = 0;
      // 確認前 1 次＋前兩個字元各 1 次，第 3 個字元前變成不是這台電腦
      await unlock(tester, valid: () async => ++checks <= 3);
      expect(input.log, [...wake, ...typed.sublist(0, 6), ...releaseAll]);
      expect(input.log.where((e) => e.contains('Enter')), isEmpty);
      expect(find.text('中途停下了，已放開所有按鍵'), findsOneWidget);
    });

    testWidgets('送到一半 App 離開前景：停下並放開所有鍵', (tester) async {
      final input = await open(tester);
      var n = 0;
      await unlock(tester, valid: () async {
        if (++n == 3) tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
        return true;
      });
      expect(input.log.where((e) => e.contains('Enter')), isEmpty);
      expect(input.log.sublist(input.log.length - 4), releaseAll);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('送出期間擋住畫面觸控與打字；送完恢復', (tester) async {
      await open(tester);
      final ctx = _shell.currentContext!;
      runUnlock(ctx, settings: settings, hostId: host, os: HostOs.macos, shell: _shell.currentState!, stillValid: () async => true);
      await settle(tester);
      await tester.tap(find.byKey(const Key('unlock-go')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(_shell.currentState!.unlocking, isTrue);
      expect(find.text('正在輸入密碼…'), findsOneWidget);
      expect(
        tester.widgetList<AbsorbPointer>(find.byType(AbsorbPointer)).any((a) => a.absorbing),
        isTrue,
      );
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(_shell.currentState!.unlocking, isFalse);
      expect(find.text('正在輸入密碼…'), findsNothing);
    });

    testWidgets('送完 5 秒內再按：不叫醒、不送，提示等一下', (tester) async {
      final input = await open(tester);
      await unlock(tester);
      final n = input.log.length;
      await unlock(tester, confirm: null);
      expect(input.log.length, n);
      expect(find.text('剛送過密碼，請等幾秒再試'), findsOneWidget);
    });

    testWidgets('Windows 選了先送 Ctrl+Alt+Del：叫醒改送它', (tester) async {
      await settings.setSendCad(host, true);
      final input = await open(tester, os: HostOs.windows);
      await unlock(tester, os: HostOs.windows, confirm: false);
      expect(input.strokes.map((s) => '${s.down ? '↓' : '↑'}${s.code}'), ['↓ControlLeft', '↓AltLeft', '↓Delete', '↑Delete', '↑AltLeft', '↑ControlLeft']);
    });
  });

  group('防止遠端卡鍵（補充 §5-2）', () {
    testWidgets('送到一半 App 進背景：最後一定是四個修飾鍵放開', (tester) async {
      setSize(tester, portrait);
      addTearDown(tester.view.reset);
      final input = FakeRemoteInput();
      await tester.pumpWidget(harness(input, keys: true));
      await settle(tester);
      await tester.longPress(find.text('Alt'));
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
    for (final (name, size) in [
      ('portrait', portrait),
      ('landscape', landscape),
      ('tablet', const Size(1180, 820)),
      ('tabletPortrait', const Size(820, 1180)),
    ]) {
      for (final b in Brightness.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('$name ${b.name} ${scale}x', (tester) async {
            setSize(tester, size);
            addTearDown(tester.view.reset);
            await tester.pumpWidget(harness(FakeRemoteInput(), keys: true, b: b, scale: scale, a11y: true));
            await settle(tester);
            final phone = size.shortestSide < 600;
            final tag = '${name}_${b.name}_${scale}x';
            if (!phone) {
              if (!_shell.currentState!.showKeys) _shell.currentState!.toggleKeys();
              await settle(tester);
              await tester.ensureVisible(find.text('更多鍵'));
              await tester.tap(find.text('更多鍵'));
              await settle(tester);
              expect(tester.takeException(), isNull);
              await saveShot(tester, tag);
              return;
            }
            if (size.width > size.height) {
              await tester.tap(handle);
              await settle(tester);
            }
            await tester.tap(find.text('Ctrl'));
            await tester.pump(const Duration(milliseconds: 400));
            expect(tester.takeException(), isNull);
            await saveShot(tester, tag);

            await tester.tap(find.byTooltip('方向鍵'));
            await settle(tester);
            expect(tester.takeException(), isNull);
            await saveShot(tester, '${tag}_dpad');

            await tester.tap(find.byTooltip('打字'));
            await settle(tester);
            expect(tester.takeException(), isNull);
            await saveShot(tester, '${tag}_typing');
            await tester.tap(find.byTooltip('收起鍵盤'));
            await settle(tester);

            await tester.tap(find.byTooltip('更多鍵'));
            await settle(tester);
            expect(tester.takeException(), isNull);
            await saveShot(tester, '${tag}_more');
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
