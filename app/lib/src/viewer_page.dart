// SPDX-License-Identifier: AGPL-3.0-only
// 在 App 內用 WebView 打開 TailRemote 主機自己的檢視器網頁，並加上原生的操作工具：
// 鍵盤列（修飾鍵、特殊鍵、F1–F12）、文字輸入（支援中文輸入法）、快捷鍵面板、直式／橫式鎖定。
//
// 這是整頁載入（不是 iframe），所以主機的 X-Frame-Options 和同源檢查都照常通過；
// 檢視器的程式碼是主機執行時送來的，App 沒有內含或修改它。
import 'dart:convert' show base64Decode;
import 'dart:io' show File, Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'dns_rescue.dart';
import 'hosts.dart';
import 'macro_page.dart';
import 'remote_input.dart';
import 'store.dart';

enum OrientationLock { auto, portrait, landscape }

class ViewerPage extends StatefulWidget {
  const ViewerPage({super.key, required this.entry, this.hostPlatform});
  final HostEntry entry;

  /// 主機作業系統（從診斷的 /api/status 來），決定快捷鍵用 Ctrl 還是 ⌘。
  final String? hostPlatform;

  @override
  State<ViewerPage> createState() => _ViewerPageState();
}

class _ViewerPageState extends State<ViewerPage> {
  late final WebViewController _controller;
  late HostOs _os = hostOsFrom(widget.hostPlatform);
  final _text = TextEditingController();
  final _textFocus = FocusNode();
  int _progress = 0;
  String? _error;
  bool _showKeys = false;
  bool _showFn = false;
  bool _enterAfterText = false;
  final Set<Mod> _latched = {};
  final Set<Mod> _locked = {};
  OrientationLock _orientation = OrientationLock.auto;
  DnsRescueProxy? _rescue;
  final _openedAt = DateTime.now();
  List<Macro> _macros = [];
  bool _macroRunning = false;
  static const _window = MethodChannel('remogate/window');

  bool get _isMobile => Platform.isAndroid || Platform.isIOS;

  @override
  void initState() {
    super.initState();
    if (_isMobile) SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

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
        if (mounted && widget.hostPlatform == null && m.message.isNotEmpty) setState(() => _os = hostOsFrom(m.message));
      })
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => setState(() => _progress = p),
        onPageStarted: (_) => setState(() => _error = null),
        onPageFinished: (_) {
          controller.runJavaScript(bridgeJs).catchError((_) {});
          // 診斷沒拿到主機作業系統（例如 DNS 救援模式）時，從同源的 /api/status 補讀。
          if (widget.hostPlatform == null) controller.runJavaScript(platformJs).catchError((_) {});
        },
        onWebResourceError: (err) {
          if (err.isForMainFrame == false) return;
          setState(() => _error = '${err.errorCode} ${err.description}');
        },
        // 只在同一台主機裡導覽；其他網址（例如說明連結）交給外部瀏覽器。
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
    if (platform is WebKitWebViewController && kDebugMode) {
      platform.setInspectable(true);
    }
    _controller = controller;
    _load(origin);
    _reloadMacros();
  }

  /// Android 上若系統 DNS 查不到、MagicDNS 查得到，先開 DNS 救援代理再載入。
  Future<void> _load(Uri origin) async {
    if (Platform.isAndroid && !widget.entry.isDirect) {
      final addr = await DnsRescueProxy.needed(widget.entry.host);
      if (addr != null) {
        final proxy = DnsRescueProxy(host: widget.entry.host, port: widget.entry.port, target: addr);
        if (await proxy.start()) {
          _rescue = proxy;
          if (mounted) {
            setState(() {});
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('DNS 救援模式：這台手機的 DNS 查不到主機，App 改用 MagicDNS 直接連線（只影響 RemoGate）。'),
              duration: Duration(seconds: 4),
            ));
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
    _text.dispose();
    _textFocus.dispose();
    super.dispose();
  }

  // ---------- 送出輸入 ----------

  Future<bool> _run(String call) async {
    try {
      final r = await _controller.runJavaScriptReturningResult('$bridgeJs\n$call');
      final ok = r == true || r.toString() == 'true' || r.toString() == '1';
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('遠端畫面還沒準備好（先連上，或這版 TailRemote 的介面不相容）'), duration: Duration(seconds: 2)),
        );
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<void> _sendCombo(KeyCombo combo) async {
    HapticFeedback.selectionClick();
    await _run(combo.toJsCall());
  }

  /// 特殊鍵：套用鎖住的修飾鍵，送完清掉一次性的。
  Future<void> _sendKey(String code) async {
    final mods = {..._latched, ..._locked}.toList()..sort((a, b) => a.index.compareTo(b.index));
    await _sendCombo(KeyCombo(code, mods));
    if (_latched.isNotEmpty) setState(_latched.clear);
  }

  Future<void> _sendText() async {
    final value = _text.text;
    if (value.isEmpty) {
      if (_enterAfterText) await _sendCombo(const KeyCombo('Enter'));
      return;
    }
    final ok = await _run(textJsCall(value));
    if (ok) {
      _text.clear();
      if (_enterAfterText) await _sendCombo(const KeyCombo('Enter'));
    }
  }

  Future<void> _pasteFromDevice() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final t = data?.text ?? '';
    if (t.isEmpty) return;
    await _run(textJsCall(t));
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
          ComboStep(:final combo) => await _run(combo.toJsCall()),
          TextStep(:final text) => await _run(textJsCall(text)),
          WaitStep(:final ms) => await Future.delayed(Duration(milliseconds: ms), () => true),
        };
        if (!ok) return;
        await Future.delayed(const Duration(milliseconds: 40));
      }
    } finally {
      if (mounted) setState(() => _macroRunning = false);
    }
  }

  Future<void> _toggleFullScreen() async {
    try {
      await _window.invokeMethod('toggleFullScreen');
    } catch (_) {}
  }

  /// 擷取遠端畫面目前的畫格，存到「下載」資料夾（macOS）。
  Future<void> _screenshot() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final r = await _controller.runJavaScriptReturningResult(captureJs);
      var b64 = r.toString();
      if (b64.startsWith('"') && b64.endsWith('"')) b64 = b64.substring(1, b64.length - 1);
      if (b64.isEmpty || b64 == 'null') {
        messenger.showSnackBar(const SnackBar(content: Text('還沒有遠端畫面可以截')));
        return;
      }
      final home = Platform.environment['HOME'] ?? '';
      final ts = DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-').substring(0, 19);
      final f = File('$home/Downloads/RemoGate-$ts.png');
      await f.writeAsBytes(base64Decode(b64));
      messenger.showSnackBar(SnackBar(content: Text('已存到「下載」：RemoGate-$ts.png')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('截圖失敗：$e')));
    }
  }

  void _toggleMod(Mod m) {
    setState(() {
      if (_locked.remove(m)) return;
      if (_latched.remove(m)) return;
      _latched.add(m);
    });
  }

  void _lockMod(Mod m) {
    HapticFeedback.mediumImpact();
    setState(() {
      _latched.remove(m);
      if (!_locked.remove(m)) _locked.add(m);
    });
  }

  Future<void> _setOrientation(OrientationLock o) async {
    setState(() => _orientation = o);
    await SystemChrome.setPreferredOrientations(switch (o) {
      OrientationLock.auto => const [],
      OrientationLock.portrait => const [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown],
      OrientationLock.landscape => const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
    });
  }

  // ---------- 面板 ----------

  Future<void> _shortcutSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
        final list = shortcutsFor(_os);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
            child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), shrinkWrap: true, children: [
              Row(children: [
                Text('快捷鍵', style: Theme.of(ctx).textTheme.titleMedium),
                const Spacer(),
                SegmentedButton<HostOs>(
                  segments: const [
                    ButtonSegment(value: HostOs.windows, label: Text('Windows')),
                    ButtonSegment(value: HostOs.macos, label: Text('Mac')),
                    ButtonSegment(value: HostOs.linux, label: Text('Linux')),
                  ],
                  selected: {_os},
                  showSelectedIcon: false,
                  onSelectionChanged: (s) {
                    setState(() => _os = s.first);
                    setSheet(() {});
                  },
                ),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final s in list)
                  ActionChip(
                    label: Text('${s.label}  ${_comboLabel(s.combo)}'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _sendCombo(s.combo);
                    },
                  ),
              ]),
              const SizedBox(height: 16),
              Text('媒體', style: Theme.of(ctx).textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final s in mediaShortcuts)
                  ActionChip(label: Text(s.label), onPressed: () => _sendCombo(s.combo)),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Text('我的巨集', style: Theme.of(ctx).textTheme.titleSmall),
                const Spacer(),
                TextButton.icon(
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('管理'),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MacroPage()));
                    await _reloadMacros();
                  },
                ),
              ]),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (_macros.isEmpty) const Text('還沒有巨集，按「管理」新增。'),
                for (final m in _macros)
                  ActionChip(
                    avatar: const Icon(Icons.playlist_play, size: 18),
                    label: Text(m.name),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _runMacro(m);
                    },
                  ),
              ]),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.content_paste),
                title: const Text('把這台裝置的剪貼簿打進遠端'),
                subtitle: const Text('以文字輸入的方式送出，不經過主機剪貼簿'),
                onTap: () {
                  Navigator.pop(ctx);
                  _pasteFromDevice();
                },
              ),
            ]),
          ),
        );
      }),
    );
  }

  String _comboLabel(KeyCombo c) {
    final parts = [for (final m in c.mods) modLabel(m, _os).split(' ').first];
    var key = c.code
        .replaceFirst(RegExp(r'^Key'), '')
        .replaceFirst(RegExp(r'^Digit'), '')
        .replaceFirst('Escape', 'Esc')
        .replaceFirst('MetaLeft', modLabel(Mod.meta, _os).split(' ').first);
    if (key.startsWith('Arrow')) key = {'ArrowUp': '↑', 'ArrowDown': '↓', 'ArrowLeft': '←', 'ArrowRight': '→'}[key] ?? key;
    return [...parts, key].join('+');
  }

  Future<void> _menu() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SwitchListTile(
              secondary: const Icon(Icons.keyboard),
              title: const Text('鍵盤列'),
              subtitle: const Text('修飾鍵、方向鍵、F1–F12、打字（可用中文輸入法）'),
              value: _showKeys,
              onChanged: (v) => Navigator.pop(ctx, v ? 'keys-on' : 'keys-off'),
            ),
            ListTile(leading: const Icon(Icons.bolt), title: const Text('快捷鍵'), onTap: () => Navigator.pop(ctx, 'shortcuts')),
            if (_isMobile)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(children: [
                  const Icon(Icons.screen_rotation),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SegmentedButton<OrientationLock>(
                      segments: const [
                        ButtonSegment(value: OrientationLock.auto, label: Text('自動')),
                        ButtonSegment(value: OrientationLock.portrait, label: Text('直式')),
                        ButtonSegment(value: OrientationLock.landscape, label: Text('橫式')),
                      ],
                      selected: {_orientation},
                      showSelectedIcon: false,
                      onSelectionChanged: (s) => Navigator.pop(ctx, 'orient-${s.first.name}'),
                    ),
                  ),
                ]),
              ),
            if (Platform.isMacOS) ...[
              ListTile(leading: const Icon(Icons.fullscreen), title: const Text('全螢幕（⌃⌘F）'), onTap: () => Navigator.pop(ctx, 'fullscreen')),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('擷取遠端畫面'),
                subtitle: const Text('原始解析度，存到「下載」'),
                onTap: () => Navigator.pop(ctx, 'screenshot'),
              ),
            ],
            ListTile(leading: const Icon(Icons.refresh), title: const Text('重新整理'), onTap: () => Navigator.pop(ctx, 'reload')),
            ListTile(leading: const Icon(Icons.open_in_browser), title: const Text('改用瀏覽器開'), onTap: () => Navigator.pop(ctx, 'browser')),
            ListTile(leading: const Icon(Icons.close), title: const Text('關閉遠端桌面'), onTap: () => Navigator.pop(ctx, 'close')),
          ]),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice.startsWith('orient-')) {
      await _setOrientation(OrientationLock.values.byName(choice.substring(7)));
      return;
    }
    switch (choice) {
      case 'keys-on':
        setState(() => _showKeys = true);
      case 'keys-off':
        setState(() => _showKeys = false);
      case 'shortcuts':
        await _shortcutSheet();
      case 'fullscreen':
        await _toggleFullScreen();
      case 'screenshot':
        await _screenshot();
      case 'reload':
        _controller.reload();
      case 'browser':
        launchUrl(widget.entry.viewerUri, mode: LaunchMode.externalApplication);
      case 'close':
        Navigator.of(context).pop();
    }
  }

  // ---------- 畫面 ----------

  Widget _keyBar(BuildContext context) {
    final wide = MediaQuery.of(context).size.shortestSide >= 600; // 平板
    final btnStyle = OutlinedButton.styleFrom(
      minimumSize: Size(wide ? 56 : 44, wide ? 44 : 38),
      padding: EdgeInsets.symmetric(horizontal: wide ? 14 : 10),
      visualDensity: VisualDensity.compact,
    );
    Widget modChip(Mod m) {
      final locked = _locked.contains(m);
      final on = locked || _latched.contains(m);
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: GestureDetector(
          onLongPress: () => _lockMod(m),
          child: FilterChip(
            label: Text(modLabel(m, _os) + (locked ? ' 🔒' : '')),
            selected: on,
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            onSelected: (_) => _toggleMod(m),
          ),
        ),
      );
    }

    Widget keyBtn(String label, String code) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: OutlinedButton(style: btnStyle, onPressed: () => _sendKey(code), child: Text(label)),
        );

    final row1 = [
      for (final m in Mod.values) modChip(m),
      for (final (label, code) in specialKeys) keyBtn(label, code),
      Padding(
        padding: const EdgeInsets.only(right: 6),
        child: FilterChip(
          label: const Text('F1–F12'),
          selected: _showFn,
          showCheckmark: false,
          visualDensity: VisualDensity.compact,
          onSelected: (v) => setState(() => _showFn = v),
        ),
      ),
      Padding(
        padding: const EdgeInsets.only(right: 6),
        child: FilledButton.tonalIcon(onPressed: _shortcutSheet, icon: const Icon(Icons.bolt, size: 18), label: const Text('快捷鍵')),
      ),
    ];

    Widget line(List<Widget> children) => wide
        ? Wrap(runSpacing: 6, children: children)
        : SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: children));

    return Material(
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.94),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            line(row1),
            if (_showFn) ...[
              const SizedBox(height: 6),
              line([for (final f in functionKeys) keyBtn(f, f)]),
            ],
            const SizedBox(height: 6),
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  focusNode: _textFocus,
                  minLines: 1,
                  maxLines: 3,
                  textInputAction: TextInputAction.send,
                  decoration: const InputDecoration(
                    isDense: true,
                    border: OutlineInputBorder(),
                    hintText: '在這裡打字再送出（可用中文輸入法）',
                  ),
                  onSubmitted: (_) {
                    _sendText();
                    _textFocus.requestFocus();
                  },
                ),
              ),
              const SizedBox(width: 6),
              Tooltip(
                message: '送出後按 Enter',
                child: FilterChip(
                  label: const Text('↵'),
                  selected: _enterAfterText,
                  showCheckmark: false,
                  onSelected: (v) => setState(() => _enterAfterText = v),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(onPressed: _sendText, icon: const Icon(Icons.send), tooltip: '送出文字'),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (_showKeys) {
          setState(() => _showKeys = false);
        } else if (await _controller.canGoBack()) {
          _controller.goBack();
        } else if (context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: CallbackShortcuts(
        // macOS：Cmd+Shift+K 開關鍵盤列（Cmd 本身的組合會送給遠端）。
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, meta: true, shift: true): () => setState(() => _showKeys = !_showKeys),
          const SingleActivator(LogicalKeyboardKey.keyF, meta: true, control: true): _toggleFullScreen,
        },
        child: Scaffold(
          backgroundColor: Colors.black,
          resizeToAvoidBottomInset: true,
          body: Column(children: [
            Expanded(
              child: Stack(children: [
                Positioned.fill(child: WebViewWidget(controller: _controller)),
                if (_progress < 100) LinearProgressIndicator(value: _progress / 100),
                if (_macroRunning)
                  const Positioned(top: 8, right: 8, child: Chip(avatar: Icon(Icons.playlist_play), label: Text('巨集執行中…'))),
                if (_error != null) _errorCard(context),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: SafeArea(
                    child: Opacity(
                      opacity: 0.6,
                      child: Row(children: [
                        FloatingActionButton.small(
                          heroTag: 'viewer-menu',
                          tooltip: 'RemoGate 選單',
                          onPressed: _menu,
                          child: const Icon(Icons.more_horiz),
                        ),
                        const SizedBox(width: 6),
                        FloatingActionButton.small(
                          heroTag: 'viewer-keys',
                          tooltip: '鍵盤列',
                          onPressed: () => setState(() => _showKeys = !_showKeys),
                          child: Icon(_showKeys ? Icons.keyboard_hide : Icons.keyboard),
                        ),
                      ]),
                    ),
                  ),
                ),
              ]),
            ),
            if (_showKeys) _keyBar(context),
          ]),
        ),
      ),
    );
  }

  Widget _errorCard(BuildContext context) => Center(
        child: Card(
          margin: const EdgeInsets.all(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.wifi_off, size: 40),
              const SizedBox(height: 8),
              Text('打不開「${widget.entry.name}」', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              const Text('回到清單按「診斷」，看是哪一步失敗。', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              Wrap(spacing: 8, children: [
                FilledButton(onPressed: () => _controller.reload(), child: const Text('重試')),
                OutlinedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('回清單')),
              ]),
            ]),
          ),
        ),
      );
}
