// SPDX-License-Identifier: AGPL-3.0-only
// 連線畫面：在 App 內用 WebView 打開 TailRemote 電腦自己的檢視器網頁，外面套 [ViewerShell]（工具列、把手、鍵盤列）。
//
// 這是整頁載入（不是 iframe），所以電腦端的 X-Frame-Options 和同源檢查都照常通過；
// 檢視器的程式碼是電腦執行時送來的，App 沒有內含或修改它。
import 'dart:convert' show base64Decode;
import 'dart:io' show File, Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../l10n/app_localizations.dart';
import '../dns_rescue.dart';
import '../hosts.dart';
import '../mouse_settings.dart';
import '../remote_input.dart';
import '../remote_keys.dart';
import '../shortcut_sheet.dart';
import '../store.dart';
import '../unlock.dart';
import 'computer_row.dart' show unlockAvailable;
import 'mouse_settings_page.dart';
import 'tokens.dart';
import 'unlock_flow.dart';
import 'unlock_settings_page.dart';
import 'viewer_shell.dart';

enum OrientationLock { auto, portrait, landscape }

/// 正式版的遠端輸入：在 WebView 裡執行 bridge JS。
class WebRemoteInput implements RemoteInput {
  WebRemoteInput(this.controller, {this.onNotReady});
  final WebViewController controller;
  final VoidCallback? onNotReady;

  Future<bool> _run(String call, {bool notify = true}) async {
    try {
      final r = await controller.runJavaScriptReturningResult('$bridgeJs\n$call');
      final ok = r == true || r.toString() == 'true' || r.toString() == '1';
      if (!ok && notify) onNotReady?.call();
      return ok;
    } catch (_) {
      return false;
    }
  }

  // 只有放開鍵（例如進背景時的保險）不提示「還沒準備好」。
  @override
  Future<bool> keys(List<KeyStroke> strokes) => _run(keysJsCall(strokes), notify: strokes.any((k) => k.down));

  @override
  Future<bool> text(String text) => _run(textJsCall(text));

  String? _css;
  String? _config;

  @override
  Future<bool> style(String? css) {
    _css = css;
    return _run(styleJsCall(css), notify: false);
  }

  @override
  Future<bool> config({required bool pan, bool tapAtFinger = true, required bool zoomHintShown, Map<String, String> aria = const {}}) {
    _config = configJsCall(pan: pan, tapAtFinger: tapAtFinger, zoomHintShown: zoomHintShown, aria: aria);
    return _run(_config!, notify: false);
  }

  @override
  Future<bool> releaseGesture() => _run(releaseGestureJsCall, notify: false);

  /// 頁面重新載入後補回樣式與觸控設定（新頁面沒有上次注入的東西）。
  void reapply() {
    if (_css != null) _run(styleJsCall(_css), notify: false);
    if (_config != null) _run(_config!, notify: false);
  }
}

class ViewerPage extends StatefulWidget {
  const ViewerPage({super.key, required this.entry, this.hostPlatform});
  final HostEntry entry;

  /// 電腦作業系統（從診斷來），決定快捷鍵用 Ctrl 還是 ⌘、哪些鍵要隱藏。
  final String? hostPlatform;

  @override
  State<ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends State<ViewerPage> {
  static const _window = MethodChannel('remogate/window');
  static const _device = MethodChannel('remogate/device');

  late final WebViewController _controller;
  late final WebRemoteInput _input;
  final _shell = GlobalKey<ViewerShellState>();
  late HostOs? _os = hostOsTryFrom(widget.hostPlatform);
  int _progress = 0;
  String? _error;
  OrientationLock _orientation = OrientationLock.auto;
  DnsRescueProxy? _rescue;
  final _openedAt = DateTime.now();
  List<Macro> _macros = [];
  bool _macroRunning = false;
  bool _hardwareKeyboard = Platform.isMacOS;

  bool get _isMobile => Platform.isAndroid || Platform.isIOS;

  @override
  void initState() {
    super.initState();
    if (_isMobile) SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    if (_isMobile) {
      _device.invokeMethod<bool>('hasKeyboard').then((v) {
        if (mounted && v != null) setState(() => _hardwareKeyboard = v);
      }).catchError((_) {});
    }

    PlatformWebViewControllerCreationParams params = const PlatformWebViewControllerCreationParams();
    if (WebViewPlatform.instance is WebKitWebViewPlatform) {
      // 讓遠端畫面的 <video> 不用點一下才播放。
      params = WebKitWebViewControllerCreationParams(
        allowsInlineMediaPlayback: true,
        mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
      );
    }
    final controller = WebViewController.fromPlatformCreationParams(params);
    final origin = widget.entry.viewerUri;

    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('RemoGatePlatform', onMessageReceived: (m) {
        if (mounted && widget.hostPlatform == null && m.message.isNotEmpty) setState(() => _os = hostOsTryFrom(m.message));
      })
      ..addJavaScriptChannel('RemoGateEvent', onMessageReceived: (m) {
        if (m.message == 'zoomed') _zoomHint();
      })
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
        onPageStarted: (_) {
          if (mounted) setState(() => _error = null);
        },
        onPageFinished: (_) {
          controller.runJavaScript(bridgeJs).catchError((_) {});
          _input.reapply();
          // 診斷沒拿到電腦作業系統時，從同源的 /api/status 補讀。
          if (widget.hostPlatform == null) controller.runJavaScript(platformJs).catchError((_) {});
        },
        onWebResourceError: (err) {
          if (err.isForMainFrame == false || !mounted) return;
          setState(() => _error = '${err.errorCode} ${err.description}');
        },
        // 只在同一台電腦裡導覽；其他網址（例如說明連結）交給外部瀏覽器。
        onNavigationRequest: (req) {
          final u = Uri.tryParse(req.url);
          if (u != null && u.scheme == origin.scheme && u.host == origin.host && u.port == origin.port) {
            return NavigationDecision.navigate;
          }
          if (u != null && (u.scheme == 'https' || u.scheme == 'http')) {
            launchUrl(u, mode: LaunchMode.externalApplication);
          }
          return NavigationDecision.prevent;
        },
      ));

    // macOS 的 WKWebView 沒有實作 setOpaque／背景色，只在行動平台設定。
    if (_isMobile) controller.setBackgroundColor(const Color(0xff000000));
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      platform.setMediaPlaybackRequiresUserGesture(false);
      if (kDebugMode) AndroidWebViewController.enableDebugging(true);
    }
    if (platform is WebKitWebViewController && kDebugMode) platform.setInspectable(true);
    _controller = controller;
    _input = WebRemoteInput(controller, onNotReady: _notReady);
    _load(origin);
    _reloadMacros();
    if (unlockAvailable) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final s = unlockSettingsFor(context);
        _unlockSettings = s;
        final has = await s.hasPassword(widget.entry.id);
        if (mounted) setState(() => _hasPassword = has);
      });
    }
  }

  UnlockSettings? _unlockSettings;
  bool _hasPassword = false;

  /// Android 上若系統查不到電腦名稱、MagicDNS 查得到，先開備用路線再載入。
  Future<void> _load(Uri origin) async {
    if (Platform.isAndroid && !widget.entry.isDirect) {
      final addr = await DnsRescueProxy.needed(widget.entry.host);
      if (addr != null) {
        final proxy = DnsRescueProxy(host: widget.entry.host, port: widget.entry.port, target: addr);
        if (await proxy.start()) {
          _rescue = proxy;
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).viewerFallbackSnack)));
          }
        } else {
          await proxy.stop();
        }
      }
    }
    if (mounted) await _controller.loadRequest(origin);
  }

  @override
  void dispose() {
    HistoryStore().add(ConnectionRecord(
      hostId: widget.entry.id,
      name: widget.entry.name,
      at: _openedAt,
      seconds: DateTime.now().difference(_openedAt).inSeconds,
      rescue: _rescue != null,
    ));
    _rescue?.stop();
    if (_isMobile) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
      SystemChrome.setPreferredOrientations(const []);
    }
    if (Platform.isAndroid) _device.invokeMethod('exclude', const <List<double>>[]).catchError((_) {});
    super.dispose();
  }

  void _notReady() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(L10n.of(context).viewerNotReady), duration: const Duration(seconds: 3)));
  }

  /// 第一次放大畫面：提示一次雙指可以移動畫面（看過就不再出現）。
  void _zoomHint() {
    final s = MouseSettings.instance;
    if (!mounted || s.zoomHintShown || !s.twoFingerPan) return;
    s.markZoomHintShown();
    final l = L10n.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(l.viewerZoomHint),
      behavior: SnackBarBehavior.floating,
      margin: _shell.currentState?.snackMargin() ?? const EdgeInsets.all(Space.l), // 不蓋住提示裡說的滾輪
      duration: const Duration(seconds: 8),
      action: SnackBarAction(label: l.actionGotIt, onPressed: () {}),
    ));
  }

  Future<void> _reloadMacros() async {
    final l = await MacroStore().load();
    if (mounted) setState(() => _macros = l);
  }

  Future<void> _runMacro(Macro m) async {
    if (_macroRunning) return;
    final p = parseMacro(m.script);
    if (p.error != null) return;
    setState(() => _macroRunning = true);
    try {
      for (final step in p.steps) {
        if (!mounted) return;
        final ok = switch (step) {
          ComboStep(:final combo) => await _input.keys(strokesFor(combo)),
          TextStep(:final text) => await _input.text(text),
          WaitStep(:final ms) => await Future.delayed(Duration(milliseconds: ms), () => true),
        };
        if (!ok) return;
        await Future.delayed(const Duration(milliseconds: 40));
      }
    } finally {
      await _input.keys(releaseAllMods);
      if (mounted) setState(() => _macroRunning = false);
    }
  }

  Future<void> _shortcuts() => showShortcutSheet(
        context,
        os: _os ?? HostOs.windows,
        onOs: (o) => setState(() => _os = o),
        macros: _macros,
        onCombo: (c) async {
          HapticFeedback.selectionClick();
          await _input.keys(strokesFor(c));
        },
        onMacro: _runMacro,
        onPaste: () async {
          final t = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
          if (t.isNotEmpty) await _input.text(t);
        },
        onMacrosChanged: _reloadMacros,
      );

  Future<void> _toggleFullScreen() async {
    try {
      await _window.invokeMethod('toggleFullScreen');
    } catch (_) {}
  }

  /// 擷取遠端畫面目前的畫格，存到「下載」資料夾（macOS）。
  Future<void> _capture() async {
    final l = L10n.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final r = await _controller.runJavaScriptReturningResult(captureJs);
      var b64 = r.toString();
      if (b64.startsWith('"') && b64.endsWith('"')) b64 = b64.substring(1, b64.length - 1);
      if (b64.isEmpty || b64 == 'null') {
        messenger.showSnackBar(SnackBar(content: Text(l.viewerCaptureNone)));
        return;
      }
      final home = Platform.environment['HOME'] ?? '';
      final ts = DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-').substring(0, 19);
      final name = 'MoksaRemote-$ts.png';
      await File('$home/Downloads/$name').writeAsBytes(base64Decode(b64));
      messenger.showSnackBar(SnackBar(content: Text(l.viewerCaptureSaved(name))));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(l.viewerCaptureFailed)));
    }
  }

  Future<void> _setOrientation(OrientationLock o) async {
    setState(() => _orientation = o);
    await SystemChrome.setPreferredOrientations(switch (o) {
      OrientationLock.auto => const [],
      OrientationLock.portrait => const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown],
      OrientationLock.landscape => const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
    });
  }

  void _onHandleRect(Rect? r) {
    if (!Platform.isAndroid) return;
    final rects = r == null ? const <List<double>>[] : [<double>[r.left, r.top, r.right, r.bottom]];
    _device.invokeMethod('exclude', rects).catchError((_) {});
  }

  /// 送密碼前、每個字元前都檢查：網址還是這台電腦、bridge 還在（§9.6-2）。
  Future<bool> _targetOk() async {
    try {
      final o = widget.entry.viewerUri;
      final u = Uri.tryParse(await _controller.currentUrl() ?? '');
      if (u == null || u.scheme != o.scheme || u.host != o.host || u.port != o.port || _error != null) return false;
      final r = await _controller.runJavaScriptReturningResult('window.__remogate&&window.__remogate.ready()?1:0');
      return r == 1 || r == true || r.toString() == '1';
    } catch (_) {
      return false;
    }
  }

  Future<void> _unlockNow() async {
    final shell = _shell.currentState;
    if (shell == null || _unlockSettings == null) return;
    await runUnlock(context, settings: _unlockSettings!, hostId: widget.entry.id, os: _os, shell: shell, stillValid: _targetOk);
    // 密碼讀不出來或螢幕鎖被拿掉時已清掉：選單換回「設定解鎖密碼」。
    final has = await _unlockSettings!.hasPassword(widget.entry.id);
    if (mounted) setState(() => _hasPassword = has);
  }

  Future<void> _setupUnlock() async {
    final s = _unlockSettings;
    if (s == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => UnlockSettingsPage(hostId: widget.entry.id, name: widget.entry.name, os: _os, settings: s),
    ));
    final has = await s.hasPassword(widget.entry.id);
    if (mounted) setState(() => _hasPassword = has);
  }

  List<ViewerMenuItem> _menuItems(L10n l) => [
        // 存了密碼＝「解鎖電腦」；還沒存＝「設定解鎖密碼」（入口不要藏在診斷頁裡）。
        if (_hasPassword)
          ViewerMenuItem(Icons.lock_open_rounded, l.unlockAction, _unlockNow)
        else if (_unlockSettings != null)
          ViewerMenuItem(Icons.key_rounded, l.unlockSetup, _setupUnlock),
        if (_isMobile)
          ViewerMenuItem(Icons.mouse_outlined, l.mouseSettingsTitle,
              () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MouseSettingsPage()))),
        if (_isMobile)
          ViewerMenuItem(Icons.screen_rotation_rounded, l.viewerOrientation, null, children: [
            for (final (o, label) in [
              (OrientationLock.auto, l.viewerOrientAuto),
              (OrientationLock.portrait, l.viewerOrientPortrait),
              (OrientationLock.landscape, l.viewerOrientLandscape),
            ])
              ViewerMenuItem(o == _orientation ? Icons.check_rounded : Icons.crop_free_rounded, label, () => _setOrientation(o)),
          ]),
        if (Platform.isMacOS) ...[
          ViewerMenuItem(Icons.fullscreen_rounded, l.viewerFullScreen, _toggleFullScreen),
          ViewerMenuItem(Icons.photo_camera_outlined, l.viewerCapture, _capture),
        ],
        ViewerMenuItem(Icons.open_in_browser_rounded, l.viewerOpenInBrowser,
            () => launchUrl(widget.entry.viewerUri, mode: LaunchMode.externalApplication)),
      ];

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return CallbackShortcuts(
      // macOS：⌘⇧K 開關鍵盤列、⌃⌘F 全螢幕（其他 ⌘ 組合交給遠端；第四階段整理）。
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyK, meta: true, shift: true): () => _shell.currentState?.toggleKeys(),
        const SingleActivator(LogicalKeyboardKey.keyF, meta: true, control: true): _toggleFullScreen,
      },
      child: ViewerShell(
        key: _shell,
        name: widget.entry.name,
        remote: WebViewWidget(controller: _controller),
        input: _input,
        os: _os,
        hasHardwareKeyboard: _hardwareKeyboard,
        showKeysInitially: _isMobile && !_hardwareKeyboard,
        onEnd: () => Navigator.of(context).pop(),
        onReload: () => _controller.reload(),
        onShortcuts: _shortcuts,
        onHandleRect: _onHandleRect,
        menuItems: _menuItems(l),
        overlays: [
          if (_progress < 100) LinearProgressIndicator(value: _progress / 100),
          if (_macroRunning)
            Positioned(top: Space.s, left: Space.s, child: Chip(avatar: const Icon(Icons.playlist_play_rounded), label: Text(l.viewerMacroRunning))),
          if (_error != null) _errorCard(context, l),
        ],
      ),
    );
  }

  Widget _errorCard(BuildContext context, L10n l) => Center(
        child: Card(
          margin: const EdgeInsets.all(Space.xl),
          child: Padding(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const ExcludeSemantics(child: Icon(Icons.link_off_rounded, size: 40)),
              const SizedBox(height: Space.s),
              Text(l.viewerOpenFailed(widget.entry.name), style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
              const SizedBox(height: Space.s),
              Text(l.viewerOpenFailedHint, textAlign: TextAlign.center),
              const SizedBox(height: Space.s),
              SelectableText(_error!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: Space.l),
              Wrap(spacing: Space.s, runSpacing: Space.s, alignment: WrapAlignment.center, children: [
                FilledButton(onPressed: () => _controller.reload(), child: Text(l.actionRetry)),
                OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: Text(l.viewerBackToList)),
              ]),
            ]),
          ),
        ),
      );
}
