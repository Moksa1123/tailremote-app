// SPDX-License-Identifier: AGPL-3.0-only
// 第二階段：電腦清單、雙欄、詳細、新增電腦（介面規劃書 §2.4、§3.1–3.5）。
// 用假的診斷結果，不連網。設定 REMOGATE_SPECIMEN_DIR 時把實際畫面存成圖（不放進 git）。
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:remogate/src/computers_model.dart';
import 'package:remogate/src/hosts.dart';
import 'package:remogate/src/probe.dart';
import 'package:remogate/src/ui/app_theme.dart';
import 'package:remogate/src/ui/computers_page.dart';
import 'package:remogate/src/ui/locale.dart';
import 'package:remogate/src/ui/status.dart';
import 'package:remogate/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

const tn = 'example-tailnet.ts.net';
final hostsJson = [
  {'name': 'Studio MacBook', 'host': 'studio.$tn', 'port': 7443, 'mode': 'tailscale'},
  {'name': '家裡桌機', 'host': 'home-pc.$tn', 'port': 7443, 'mode': 'tailscale'},
  {'name': '辦公室 Windows', 'host': 'office.$tn', 'port': 7443, 'mode': 'tailscale'},
  {'name': 'Linux 伺服器', 'host': 'nas.$tn', 'port': 7443, 'mode': 'tailscale'},
  {'name': '會議室電腦', 'host': 'meeting.$tn', 'port': 7443, 'mode': 'tailscale'},
];

/// 假診斷：每台一種狀態；會議室電腦一直「檢查中」直到 [pending] 完成。
class FakeProbe {
  final pending = Completer<void>();

  Future<ProbeReport> call(HostEntry e) async {
    final r = ProbeReport(e);
    r.steps.add(const ProbeStep(CheckState.ok, StepKind.tailscaleUp));
    switch (e.host.split('.').first) {
      case 'studio':
        r
          ..reachable = true
          ..latencyMs = 32
          ..verdict = Verdict.ready
          ..summary = const HostSummary(platform: 'macos', version: '2.2.0')
          ..steps.addAll(const [
            ProbeStep(CheckState.ok, StepKind.nameFound, '192.0.2.10'),
            ProbeStep(CheckState.ok, StepKind.certOk, '2027-03-01'),
            ProbeStep(CheckState.ok, StepKind.webOk),
          ]);
      case 'home-pc':
        r
          ..verdict = Verdict.notFound
          ..steps.addAll(const [ProbeStep(CheckState.fail, StepKind.nameNotFound), ProbeStep(CheckState.warn, StepKind.magicNotFound)]);
      case 'office':
        r
          ..reachable = true
          ..rescue = true
          ..verdict = Verdict.fallback
          ..summary = const HostSummary(platform: 'windows')
          ..steps.addAll(const [
            ProbeStep(CheckState.info, StepKind.nameNotFound),
            ProbeStep(CheckState.ok, StepKind.magicFound, '192.0.2.12'),
            ProbeStep(CheckState.info, StepKind.hostFine),
            ProbeStep(CheckState.ok, StepKind.fallbackReady),
          ]);
      case 'nas':
        r
          ..reachable = true
          ..latencyMs = 18
          ..verdict = Verdict.someFailed
          ..summary = const HostSummary(platform: 'linux', updateAvailable: '2.3.0')
          ..steps.addAll(const [ProbeStep(CheckState.ok, StepKind.webOk), ProbeStep(CheckState.warn, StepKind.noAccessibility)]);
      default:
        await pending.future;
    }
    return r;
  }
}

Future<ComputersModel> makeModel(FakeProbe probe, {List<Map<String, Object>>? hosts, bool tailscale = true}) async {
  SharedPreferences.setMockInitialValues({'remogate.hosts.v1': jsonEncode(hosts ?? hostsJson)});
  final m = ComputersModel(probe: probe.call, tailscaleCheck: () async => tailscale);
  unawaited(m.load());
  return m;
}

final _shot = GlobalKey();

Widget harness(ComputersModel m, {Brightness b = Brightness.light, double scale = 1}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  locale: appLocale,
  supportedLocales: const [appLocale],
  localizationsDelegates: appLocalizationsDelegates,
  theme: buildAppTheme(b),
  builder: (context, child) => RepaintBoundary(
    key: _shot,
    child: MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
  ),
  home: ComputersPage(
    model: m,
    onOpenHelp: () {},
    onOpenSettings: () {},
    viewerBuilder: (e, _) => Scaffold(body: Text('VIEWER ${e.name}')),
  ),
);

void setSize(WidgetTester tester, Size s) {
  tester.view.physicalSize = s * 2;
  tester.view.devicePixelRatio = 2;
}

/// 等清單載入與診斷（會議室電腦會一直檢查中，所以不能用 pumpAndSettle）。
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> saveShot(WidgetTester tester, String name) async {
  final dir = Platform.environment['REMOGATE_SPECIMEN_DIR'];
  if (dir == null) return;
  // 測試預設把陰影畫成實心黑框；截圖時暫時改畫真的陰影，圖才像真機，截完改回來。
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
    File('$dir/p2_$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
  debugDisableShadows = true;
  repaintAll(_shot.currentContext!.findRenderObject()!);
  await tester.pump();
}

void main() {
  late FakeProbe probe;
  setUp(() => probe = FakeProbe());
  tearDown(() {
    if (!probe.pending.isCompleted) probe.pending.complete();
  });

  test('有提醒時依嚴重度說會怎樣', () async {
    final l = await L10n.delegate.load(appLocale);
    final e = makeEntry(name: 'x', parsed: parseHostInput('https://x.$tn:7443'));
    String label(List<StepKind> kinds) {
      final r = ProbeReport(e)
        ..reachable = true
        ..steps.add(const ProbeStep(CheckState.ok, StepKind.webOk))
        ..steps.addAll([for (final k in kinds) ProbeStep(CheckState.warn, k)]);
      return HostStatus.readyWithIssues.label(l, r);
    }

    expect(label([StepKind.noScreenRecording, StepKind.noAccessibility]), '可以連線・看不到畫面');
    expect(label([StepKind.noAccessibility]), '可以連線・只能看');
    expect(label([StepKind.portClosed, StepKind.webForbidden]), '可以連線・有 2 個提醒');
  });

  test('Tailscale 卡：全部連不上才警示；有連得上改資訊卡；還在檢查先不顯示；Tailscale 有連就不顯示', () async {
    Future<ComputersModel> loaded(List<Map<String, Object>> hosts, {bool tailscale = false}) async {
      final m = await makeModel(probe, hosts: hosts, tailscale: tailscale);
      while (!m.loaded || m.tailscaleUp == null) {
        await Future<void>.delayed(Duration.zero);
      }
      await Future.wait([for (final h in m.hosts) Future.doWhile(() async => !(m.reports.containsKey(h.id) || m.checking.contains(h.id)))]);
      await Future<void>.delayed(Duration.zero);
      return m;
    }

    expect((await loaded([])).tailscaleNotice, TailscaleNotice.blocking);
    expect((await loaded([hostsJson[1]])).tailscaleNotice, TailscaleNotice.blocking); // 家裡桌機：找不到
    expect((await loaded([hostsJson[4]])).tailscaleNotice, isNull); // 會議室：還在檢查
    final partial = await loaded([hostsJson[0], hostsJson[1]]);
    expect(partial.reachableCount, 1);
    expect(partial.tailscaleNotice, TailscaleNotice.partial);
    partial.dismissPartialNotice();
    expect(partial.tailscaleNotice, isNull);
    expect((await loaded([hostsJson[1]], tailscale: true)).tailscaleNotice, isNull);
  });

  group('手機（360 寬）', () {
    testWidgets('清單：五種狀態、報讀整列一句、點列依狀態連線或看原因', (tester) async {
      setSize(tester, const Size(360, 780));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe);
      await tester.pumpWidget(harness(m));
      await settle(tester);

      expect(find.textContaining('可以連線・32 毫秒'), findsOneWidget);
      expect(find.textContaining('連不上・點看原因'), findsOneWidget);
      expect(find.textContaining('可以連線（備用路線）'), findsOneWidget);
      expect(find.textContaining('可以連線・只能看'), findsOneWidget); // 缺輔助使用權限
      expect(find.textContaining('檢查中'), findsOneWidget);
      expect(find.bySemanticsLabel('Studio MacBook，可以連線・32 毫秒'), findsOneWidget);
      expect(find.byTooltip('家裡桌機 的更多動作'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byTooltip('搜尋'), findsOneWidget); // 5 台以上才有

      // 可以連線 → 直接連線
      await tester.tap(find.text('Studio MacBook').first);
      await settle(tester);
      expect(find.text('VIEWER Studio MacBook'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await settle(tester);

      // 連不上 → 打開詳細（診斷）
      await tester.tap(find.text('家裡桌機'));
      await settle(tester);
      expect(find.text('診斷步驟'), findsOneWidget);
      expect(find.text('這台裝置找不到電腦名稱'), findsOneWidget);
      expect(find.text('找不到這台電腦。'), findsOneWidget);
      // 連不上：主要按鈕是「重新診斷」，「連線」降為外框按鈕但仍可按；底下不再重複一顆重新診斷
      expect(find.widgetWithText(FilledButton, '重新診斷'), findsOneWidget);
      expect(find.text('重新診斷'), findsOneWidget);
      expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, '連線')).onPressed, isNotNull);
      await saveShot(tester, 'detail_unreachable_360');
    });

    testWidgets('備用路線：系統找不到名稱顯示成說明，不是失敗（§2.4）', (tester) async {
      setSize(tester, const Size(360, 1400));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe);
      await tester.pumpWidget(harness(m));
      await settle(tester);
      await tester.tap(find.byTooltip('辦公室 Windows 的更多動作'));
      await settle(tester);
      await tester.tap(find.text('診斷').last);
      await settle(tester);
      final icon = find.descendant(
        of: find.ancestor(of: find.text('這台裝置找不到電腦名稱'), matching: find.byType(Row)).first,
        matching: find.byType(Icon),
      );
      expect(tester.widget<Icon>(icon.first).icon, Icons.info_rounded);
      await saveShot(tester, 'detail_fallback_360');
    });

    testWidgets('刪除要確認，可以復原', (tester) async {
      setSize(tester, const Size(360, 780));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe);
      await tester.pumpWidget(harness(m));
      await settle(tester);
      await tester.tap(find.byTooltip('家裡桌機 的更多動作'));
      await settle(tester);
      await tester.tap(find.text('刪除'));
      await settle(tester);
      expect(find.text('要刪除「家裡桌機」嗎？'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, '刪除'));
      await settle(tester);
      expect(m.hosts.any((h) => h.name == '家裡桌機'), isFalse);
      expect(find.text('已刪除「家裡桌機」'), findsOneWidget);
      await tester.tap(find.text('復原'));
      await settle(tester);
      expect(m.hosts[1].name, '家裡桌機');
    });

    testWidgets('搜尋：返回鍵先關搜尋', (tester) async {
      setSize(tester, const Size(360, 780));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe);
      await tester.pumpWidget(harness(m));
      await settle(tester);
      await tester.tap(find.byTooltip('搜尋'));
      await settle(tester);
      await tester.enterText(find.byType(TextField), 'linux');
      await settle(tester);
      expect(find.text('Linux 伺服器'), findsOneWidget);
      expect(find.text('Studio MacBook'), findsNothing);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('Studio MacBook'), findsOneWidget);
      expect(find.byTooltip('搜尋'), findsOneWidget);
    });

    testWidgets('空清單：說明＋新增按鈕；Tailscale 沒連上時有警示卡', (tester) async {
      setSize(tester, const Size(360, 780));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe, hosts: [], tailscale: false);
      await tester.pumpWidget(harness(m));
      await settle(tester);
      expect(find.text('還沒有電腦'), findsOneWidget);
      expect(find.textContaining('這台裝置的 Tailscale 沒有連上'), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      await saveShot(tester, 'empty_360');
    });

    testWidgets('Tailscale 沒連上但還有電腦連得上：改成可關掉的資訊卡，不說「連不上」', (tester) async {
      setSize(tester, const Size(360, 780));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe, tailscale: false);
      await tester.pumpWidget(harness(m));
      await settle(tester);
      expect(m.tailscaleNotice, TailscaleNotice.partial);
      expect(find.textContaining('沒有連上'), findsNothing);
      expect(find.textContaining('這台裝置沒有開 Tailscale', findRichText: true), findsOneWidget);
      expect(find.textContaining('連到 3 台電腦'), findsOneWidget); // studio、office（備用路線）、nas
      await tester.tap(find.byTooltip('關閉這則說明'));
      await settle(tester);
      expect(find.textContaining('這台裝置沒有開 Tailscale', findRichText: true), findsNothing);
    });

    testWidgets('新增電腦：錯誤用 errorText、警告要按「仍要加入」', (tester) async {
      setSize(tester, const Size(360, 780));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe, hosts: []);
      await tester.pumpWidget(harness(m));
      await settle(tester);
      await tester.tap(find.text('新增電腦'));
      await settle(tester);
      expect(find.byType(Dialog), findsNothing); // 手機是全螢幕

      await tester.enterText(find.byType(TextField).first, 'my-pc');
      await tester.tap(find.widgetWithText(FilledButton, '加入'));
      await settle(tester);
      final field = tester.widget<TextField>(find.byType(TextField).first);
      expect(field.decoration!.errorText, contains('短名稱'));
      await saveShot(tester, 'add_error_360');

      // 從名稱欄按「完成」送出時出錯：焦點回到網址欄（毒舌第二階段必修 2）
      await tester.tap(find.byType(TextField).last);
      await tester.pump();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await settle(tester);
      final urlEditable = tester.widget<EditableText>(find.descendant(of: find.byType(TextField).first, matching: find.byType(EditableText)));
      expect(urlEditable.focusNode.hasPrimaryFocus, isTrue);

      await tester.enterText(find.byType(TextField).first, 'http://192.168.1.10:7444');
      await tester.tap(find.widgetWithText(FilledButton, '加入'));
      await settle(tester);
      expect(find.textContaining('區網 IP'), findsOneWidget);
      expect(find.widgetWithText(FilledButton, '仍要加入'), findsOneWidget);
      await saveShot(tester, 'add_warning_360');
      await tester.tap(find.widgetWithText(FilledButton, '仍要加入'));
      await settle(tester);
      expect(m.hosts.single.host, '192.168.1.10');
    });
  });

  group('寬螢幕（雙欄）', () {
    testWidgets('自動選第一台；點一下選取、雙擊或 Enter 連線；選取有語意', (tester) async {
      setSize(tester, const Size(1280, 800));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe);
      await tester.pumpWidget(harness(m));
      await settle(tester);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('5 台電腦'), findsOneWidget);
      // 右欄是第一台的詳細
      expect(find.text('TailRemote 版本'), findsOneWidget);
      expect(find.text('2.2.0'), findsOneWidget);

      await tester.tap(find.text('Linux 伺服器'));
      await tester.pump(const Duration(milliseconds: 400)); // 超過雙擊間隔
      expect(find.textContaining('電腦的 TailRemote 有新版 2.3.0'), findsOneWidget);
      final sem = tester.getSemantics(find.bySemanticsLabel(RegExp('^Linux 伺服器，')));
      expect(sem.flagsCollection.isSelected, ui.Tristate.isTrue);
      await saveShot(tester, 'wide_1280');

      // 觸控點兩下不連線（平板容易誤觸），只是選取
      await tester.tap(find.text('Studio MacBook').first);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Studio MacBook').first);
      await settle(tester);
      expect(find.text('VIEWER Studio MacBook'), findsNothing);

      // 滑鼠雙擊連線
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Studio MacBook').first, kind: PointerDeviceKind.mouse);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text('Studio MacBook').first, kind: PointerDeviceKind.mouse);
      await settle(tester);
      expect(find.text('VIEWER Studio MacBook'), findsOneWidget);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await settle(tester);

      // Enter 連線（焦點在選取的列上）
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(find.text('VIEWER Studio MacBook'), findsOneWidget);
    });

    testWidgets('Tab 到「⋯」按 Enter 是開選單不是連線；選單裡 Enter 選刪除會跳確認', (tester) async {
      setSize(tester, const Size(1280, 800));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe);
      await tester.pumpWidget(harness(m));
      await settle(tester);

      await tester.tap(find.text('Linux 伺服器'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      final focused = FocusManager.instance.primaryFocus?.context;
      expect(focused, isNotNull);
      final tip = focused!.findAncestorWidgetOfExactType<Tooltip>();
      expect(tip?.message, 'Linux 伺服器 的更多動作');

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(find.textContaining('VIEWER'), findsNothing);
      expect(find.widgetWithText(MenuItemButton, '刪除'), findsOneWidget);

      bool onDelete() {
        final ctx = FocusManager.instance.primaryFocus?.context;
        final item = ctx?.findAncestorWidgetOfExactType<MenuItemButton>();
        final child = item?.child;
        return child is Text && child.data == '刪除';
      }

      for (var i = 0; i < 8 && !onDelete(); i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pump();
      }
      expect(onDelete(), isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(find.textContaining('VIEWER'), findsNothing);
      expect(find.text('要刪除「Linux 伺服器」嗎？'), findsOneWidget);
    });

    testWidgets('手機上開著詳細頁時視窗變寬：改在雙欄選取那台（§3.3）', (tester) async {
      setSize(tester, const Size(411, 800));
      addTearDown(tester.view.reset);
      final m = await makeModel(probe);
      await tester.pumpWidget(harness(m));
      await settle(tester);
      await tester.tap(find.text('家裡桌機'));
      await settle(tester);
      expect(find.text('診斷步驟'), findsOneWidget);

      setSize(tester, const Size(1024, 800));
      await settle(tester);
      expect(find.text('5 台電腦'), findsOneWidget); // 回到雙欄
      final sem = tester.getSemantics(find.bySemanticsLabel(RegExp('^家裡桌機，')));
      expect(sem.flagsCollection.isSelected, ui.Tristate.isTrue);
    });
  });

  group('四種寬度 × 淺深 × 字級 2x 沒有溢位（實際畫面）', () {
    for (final size in const [Size(360, 780), Size(411, 860), Size(900, 700), Size(1280, 800)]) {
      for (final b in Brightness.values) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('${size.width.round()} ${b.name} ${scale}x', (tester) async {
            setSize(tester, size);
            addTearDown(tester.view.reset);
            final m = await makeModel(probe);
            await tester.pumpWidget(harness(m, b: b, scale: scale));
            await settle(tester);
            expect(tester.takeException(), isNull);
            await saveShot(tester, 'list_${size.width.round()}_${b.name}_${scale}x');
          });
        }
      }
    }
  });
}
