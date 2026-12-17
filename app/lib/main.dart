// SPDX-License-Identifier: AGPL-3.0-only
// RemoGate：TailRemote 的非官方連線 App（Android／macOS）。
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n/app_localizations.dart';
import 'src/checklist.dart';
import 'src/hosts.dart';
import 'src/probe.dart';
import 'src/store.dart';
import 'src/theme.dart';
import 'src/ui/app_theme.dart';
import 'src/viewer_page.dart';

const appVersion = '0.3.0';
const sourceUrl = 'https://github.com/Moksa1123/tailremote-app';

/// 介面語言固定為台灣正體中文（§2.2）。
const appLocale = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW');

void main() => runApp(const RemoGateApp());

class RemoGateApp extends StatelessWidget {
  const RemoGateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => L10n.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: appLocale,
      supportedLocales: const [appLocale],
      localizationsDelegates: L10n.localizationsDelegates,
      themeMode: ThemeMode.system,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _store = HostStore();
  final _historyStore = HistoryStore();
  List<ConnectionRecord> _history = [];
  List<HostEntry> _hosts = [];
  final Map<String, ProbeReport?> _reports = {};
  final Set<String> _checking = {};
  int _tab = 0;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _store.load().then((list) {
      setState(() {
        _hosts = list;
        _loaded = true;
      });
      _checkAll();
    });
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final h = await _historyStore.load();
    if (mounted) setState(() => _history = h);
  }

  Future<void> _check(HostEntry e) async {
    setState(() => _checking.add(e.id));
    final r = await runProbe(e);
    if (!mounted) return;
    setState(() {
      _checking.remove(e.id);
      _reports[e.id] = r;
    });
  }

  void _checkAll() {
    for (final e in _hosts) {
      _check(e);
    }
  }

  Future<void> _save() => _store.save(_hosts);

  Future<void> _addHost() async {
    final entry = await showDialog<HostEntry>(context: context, builder: (_) => AddHostDialog(existing: _hosts));
    if (entry == null) return;
    setState(() => _hosts = [..._hosts, entry]);
    await _save();
    _check(entry);
  }

  Future<void> _delete(HostEntry e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('刪除主機'),
        content: Text('要從清單刪除「${e.name}」嗎？\n不會動到那台電腦。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error, foregroundColor: Theme.of(ctx).colorScheme.onError),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('刪除'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() {
      _hosts = _hosts.where((x) => x.id != e.id).toList();
      _reports.remove(e.id);
    });
    await _save();
  }

  Future<void> _open(HostEntry e) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ViewerPage(entry: e, hostPlatform: _reports[e.id]?.summary?.platform),
    ));
    // ViewerPage 關掉時才寫紀錄，稍等一下再讀。
    await Future.delayed(const Duration(milliseconds: 300));
    await _loadHistory();
  }

  void _showHistory() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (ctx, scroll) => ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
          Row(children: [
            Expanded(child: Text('連線紀錄', style: Theme.of(ctx).textTheme.titleLarge)),
            if (_history.isNotEmpty)
              TextButton.icon(
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: const Text('清除'),
                onPressed: () async {
                  await _historyStore.clear();
                  await _loadHistory();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
          ]),
          Text('只存在這台裝置，最多 $historyLimit 筆。', style: Theme.of(ctx).textTheme.bodySmall),
          const SizedBox(height: gap),
          if (_history.isEmpty)
            const _EmptyState(icon: Icons.history, title: '還沒有紀錄', body: '開過遠端桌面之後，這裡會列出時間和連了多久。'),
          for (final r in _history)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  leading: IconBadge(
                    icon: r.rescue ? Icons.health_and_safety_outlined : Icons.desktop_windows_outlined,
                    size: 38,
                  ),
                  title: Text(r.name),
                  subtitle: Text('${formatWhen(r.at)}・${formatDuration(r.seconds)}${r.rescue ? '・DNS 救援模式' : ''}'),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  void _showReport(HostEntry e) {
    final r = _reports[e.id];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (ctx, scroll) => ReportView(entry: e, report: r, scroll: scroll, onRetry: () {
          Navigator.pop(ctx);
          _check(e).then((_) => _showReport(e));
        }),
      ),
    );
  }

  void _showQr(HostEntry e) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('掃碼開啟「${e.name}」'),
        content: SizedBox(
          width: 320,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(radiusControl)),
              child: QrImageView(data: e.viewerUri.toString(), size: 240, backgroundColor: Colors.white),
            ),
            const SizedBox(height: gap),
            SelectableText(e.viewerUri.toString(), textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.bodySmall),
            const SizedBox(height: gap),
            const _NumberedLines(['手機先打開 Tailscale', '相機掃上面的 QR code（用瀏覽器開）', '或在手機的 RemoGate 新增這個網址']),
          ]),
        ),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.copy, size: 18),
            onPressed: () => Clipboard.setData(ClipboardData(text: e.viewerUri.toString())),
            label: const Text('複製網址'),
          ),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('關閉')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _hostsPage(),
      HelpPage(os: Platform.operatingSystem),
      WorkshopPage(hosts: _hosts, onQr: _showQr),
      const AboutPage(),
    ];
    const dests = [
      (Icons.computer_outlined, Icons.computer, '我的電腦'),
      (Icons.help_outline, Icons.help, '連不上？'),
      (Icons.co_present_outlined, Icons.co_present, '工作坊'),
      (Icons.info_outline, Icons.info, '關於'),
    ];
    // 平板、Mac 視窗夠寬時改用側邊導覽列。
    final wide = MediaQuery.of(context).size.width >= 720;
    final c = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: wide ? 20 : 16,
        title: Row(children: [
          const IconBadge(icon: Icons.sensor_door_outlined, size: 34),
          const SizedBox(width: 10),
          const Text('RemoGate'),
          const SizedBox(width: 6),
          Text('遙控門', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: c.onSurfaceVariant)),
        ]),
        actions: [
          if (_tab == 0) IconButton(tooltip: '連線紀錄', onPressed: _showHistory, icon: const Icon(Icons.history)),
          if (_tab == 0) IconButton(tooltip: '全部重新檢查', onPressed: _checkAll, icon: const Icon(Icons.refresh)),
          const SizedBox(width: 4),
        ],
      ),
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                labelType: NavigationRailLabelType.all,
                groupAlignment: -0.9,
                destinations: [
                  for (final (i, s, l) in dests) NavigationRailDestination(icon: Icon(i), selectedIcon: Icon(s), label: Text(l)),
                ],
              ),
              Expanded(child: pages[_tab]),
            ])
          : pages[_tab],
      floatingActionButton: _tab == 0 && _hosts.isNotEmpty
          ? FloatingActionButton.extended(onPressed: _addHost, icon: const Icon(Icons.add), label: const Text('新增電腦'))
          : null,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: [for (final (i, s, l) in dests) NavigationDestination(icon: Icon(i), selectedIcon: Icon(s), label: l)],
            ),
    );
  }

  Widget _hostsPage() {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    if (_hosts.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: _EmptyState(
            icon: Icons.add_to_queue,
            title: '還沒有電腦',
            body: '在被控制的電腦打開 TailRemote，複製它顯示的網址\n（像 https://my-pc.example-tailnet.ts.net:7443），\n再按下面的按鈕貼上。',
            action: FilledButton.icon(onPressed: _addHost, icon: const Icon(Icons.add), label: const Text('新增電腦')),
          ),
        ),
      );
    }
    Widget card(HostEntry e) => HostCard(
          entry: e,
          report: _reports[e.id],
          checking: _checking.contains(e.id),
          lastConnected: _history.where((r) => r.hostId == e.id).firstOrNull?.at,
          onOpen: () => _open(e),
          onDiagnose: () => _showReport(e),
          onQr: () => _showQr(e),
          onDelete: () => _delete(e),
        );
    return RefreshIndicator(
      onRefresh: () async => _checkAll(),
      child: LayoutBuilder(builder: (context, c) {
        // 平板／寬視窗：卡片排成多欄，內容最寬 1280。
        final width = c.maxWidth.clamp(0.0, 1280.0);
        final side = (c.maxWidth - width) / 2 + 16;
        final cols = (width / 400).floor().clamp(1, 3);
        final w = (width - 32 - (cols - 1) * gap) / cols;
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, 8, side, 104),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _Overview(reports: [for (final e in _hosts) _reports[e.id]], checking: _checking.length, total: _hosts.length),
            const SizedBox(height: gap),
            Wrap(spacing: gap, runSpacing: gap, children: [for (final e in _hosts) SizedBox(width: w, child: card(e))]),
          ]),
        );
      }),
    );
  }
}

/// 清單最上面的一行總覽：幾台可以連、幾台有問題。
class _Overview extends StatelessWidget {
  const _Overview({required this.reports, required this.checking, required this.total});
  final List<ProbeReport?> reports;
  final int checking, total;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final ok = reports.where((r) => r != null && r.overall != CheckState.fail).length;
    final bad = reports.where((r) => r != null && r.overall == CheckState.fail).length;
    final okC = statusColors(CheckState.ok, c), badC = statusColors(CheckState.fail, c);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
      child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text('$total 台電腦', style: Theme.of(context).textTheme.titleSmall),
        if (checking > 0) Pill(label: '檢查中 $checking', icon: Icons.sync),
        if (ok > 0) Pill(label: '可連線 $ok', icon: Icons.check_circle_rounded, fg: okC.fg, bg: okC.bg),
        if (bad > 0) Pill(label: '連不上 $bad', icon: Icons.cancel_rounded, fg: badC.fg, bg: badC.bg),
      ]),
    );
  }
}

IconData osIcon(String? platform) => switch ((platform ?? '').toLowerCase()) {
      'macos' || 'mac' || 'darwin' => Icons.laptop_mac,
      'windows' => Icons.desktop_windows_outlined,
      'linux' || 'omarchy' => Icons.terminal,
      _ => Icons.computer_outlined,
    };

String osName(String? platform) => switch ((platform ?? '').toLowerCase()) {
      'macos' || 'mac' || 'darwin' => 'macOS',
      'windows' => 'Windows',
      'linux' => 'Linux',
      'omarchy' => 'Omarchy',
      final p => p,
    };

class HostCard extends StatelessWidget {
  const HostCard({
    super.key,
    required this.entry,
    required this.report,
    required this.checking,
    this.lastConnected,
    required this.onOpen,
    required this.onDiagnose,
    required this.onQr,
    required this.onDelete,
  });
  final HostEntry entry;
  final ProbeReport? report;
  final bool checking;
  final DateTime? lastConnected;
  final VoidCallback onOpen, onDiagnose, onQr, onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final r = report;
    final s = r?.summary;
    final Widget status;
    if (checking) {
      status = const Pill(label: '檢查中…', icon: Icons.sync);
    } else if (r == null) {
      status = const Pill(label: '尚未檢查', icon: Icons.help_outline);
    } else {
      final sc = statusColors(r.overall, c);
      status = Pill(label: r.headline, icon: statusIcon(r.overall), fg: sc.fg, bg: sc.bg);
    }
    final hostLabel = entry.port == (entry.isDirect ? directPort : defaultPort) ? entry.host : '${entry.host}:${entry.port}';
    final meta = [
      if (s?.platform != null) osName(s!.platform),
      if (s?.version != null) 'TailRemote ${s!.version}',
      if (s != null && s.codecs.isNotEmpty) s.codecs.join('／'),
    ];

    return Card(
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconBadge(icon: osIcon(s?.platform)),
              const SizedBox(width: gap),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(entry.name, style: theme.textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text(hostLabel, style: theme.textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                ]),
              ),
              PopupMenuButton<String>(
                tooltip: '更多',
                onSelected: (v) => switch (v) { 'qr' => onQr(), 'delete' => onDelete(), _ => onDiagnose() },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'diagnose', child: ListTile(leading: Icon(Icons.troubleshoot), title: Text('診斷'))),
                  PopupMenuItem(value: 'qr', child: ListTile(leading: Icon(Icons.qr_code_2), title: Text('QR code'))),
                  PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline), title: Text('刪除'))),
                ],
              ),
            ]),
            const SizedBox(height: gap),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                status,
                Pill(label: entry.isDirect ? '直連' : 'Tailscale', icon: entry.isDirect ? Icons.lan_outlined : Icons.vpn_lock_outlined),
                if (s?.updateAvailable != null)
                  Pill(label: '主機可更新 ${s!.updateAvailable}', icon: Icons.system_update_alt, fg: c.tertiary, bg: c.tertiaryContainer),
              ]),
            ),
            if (meta.isNotEmpty || lastConnected != null) ...[
              const SizedBox(height: 8),
              Text(
                [...meta, if (lastConnected != null) '上次連線 ${formatWhen(lastConnected!)}'].join('・'),
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Row(children: [
                Expanded(
                  child: FilledButton.icon(onPressed: onOpen, icon: const Icon(Icons.play_arrow_rounded), label: const Text('連線')),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(onPressed: onDiagnose, icon: const Icon(Icons.troubleshoot, size: 18), label: const Text('診斷')),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class ReportView extends StatelessWidget {
  const ReportView({super.key, required this.entry, required this.report, required this.scroll, required this.onRetry});
  final HostEntry entry;
  final ProbeReport? report;
  final ScrollController scroll;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final r = report;
    final overall = r?.overall ?? CheckState.info;
    final oc = statusColors(overall, c);
    return ListView(controller: scroll, padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
      Row(children: [
        IconBadge(icon: statusIcon(overall), fg: oc.fg, bg: oc.bg, size: 48),
        const SizedBox(width: gap),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry.name, style: theme.textTheme.titleLarge),
            Text(r?.headline ?? '還沒檢查過', style: theme.textTheme.bodyMedium?.copyWith(color: oc.fg, fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
      if (r != null) ...[
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: oc.bg, borderRadius: BorderRadius.circular(radiusControl)),
          child: Text(r.verdict),
        ),
        const SectionTitle('檢查步驟'),
        for (final (i, s) in r.steps.indexed) _StepRow(step: s, last: i == r.steps.length - 1),
      ],
      const SizedBox(height: 16),
      FilledButton.tonalIcon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('重新診斷')),
    ]);
  }
}

/// 診斷步驟：左邊狀態圖示＋連接線，右邊標題與說明。
class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.last});
  final ProbeStep step;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sc = statusColors(step.state, theme.colorScheme);
    return IntrinsicHeight(
      child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          width: 28,
          child: Column(children: [
            Icon(statusIcon(step.state), color: sc.fg, size: 22),
            if (!last) Expanded(child: Container(width: 2, margin: const EdgeInsets.symmetric(vertical: 4), color: theme.colorScheme.outlineVariant)),
          ]),
        ),
        const SizedBox(width: gap),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: last ? 0 : 16, top: 1),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(step.title, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurface)),
              if (step.detail.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(step.detail, style: theme.textTheme.bodySmall),
              ],
            ]),
          ),
        ),
      ]),
    );
  }
}

class AddHostDialog extends StatefulWidget {
  const AddHostDialog({super.key, required this.existing});
  final List<HostEntry> existing;
  @override
  State<AddHostDialog> createState() => _AddHostDialogState();
}

class _AddHostDialogState extends State<AddHostDialog> {
  final _name = TextEditingController();
  final _host = TextEditingController();
  String? _error;
  List<String> _warnings = [];
  HostEntry? _pending;

  void _submit() {
    final p = parseHostInput(_host.text);
    if (!p.ok) {
      setState(() {
        _error = p.error;
        _warnings = [];
      });
      return;
    }
    final e = makeEntry(name: _name.text, parsed: p);
    if (widget.existing.any((x) => x.id == e.id)) {
      setState(() => _error = '這台主機已經在清單裡了');
      return;
    }
    // 有警告時先顯示，再按一次才加入。
    if (p.warnings.isNotEmpty && _pending?.id != e.id) {
      setState(() {
        _error = null;
        _warnings = p.warnings;
        _pending = e;
      });
      return;
    }
    Navigator.pop(context, e);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    Widget note(String text, CheckState s) {
      final sc = statusColors(s, c);
      return Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: sc.bg, borderRadius: BorderRadius.circular(10)),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(statusIcon(s), size: 18, color: sc.fg),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: sc.fg))),
        ]),
      );
    }

    return AlertDialog(
      icon: const Icon(Icons.add_to_queue),
      title: const Text('新增要控制的電腦'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextField(
              controller: _name,
              maxLength: 40,
              decoration: const InputDecoration(labelText: '名稱', hintText: '例如：家裡的桌機', prefixIcon: Icon(Icons.label_outline)),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _host,
              autocorrect: false,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'TailRemote 網址', hintText: 'my-pc.example-tailnet.ts.net', prefixIcon: Icon(Icons.link)),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: gap),
            Text(
              '在被控制的電腦打開 TailRemote，複製它顯示的 https 網址。不能用 100.x IP 開 https；'
              '手機查不到名稱時，可以改填直連網址 http://100.x.x.x:7444（主機要先開直連模式）。',
              style: theme.textTheme.bodySmall,
            ),
            if (_error != null) note(_error!, CheckState.fail),
            for (final w in _warnings) note(w, CheckState.warn),
          ]),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(onPressed: _submit, child: Text(_pending != null ? '確定加入' : '加入')),
      ],
    );
  }
}

/// 一般頁面的外框：內容置中、最寬 760。
class _Page extends StatelessWidget {
  const _Page({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 32), children: children),
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.title, required this.body, this.action});
  final IconData icon;
  final String title, body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        IconBadge(icon: icon, size: 72),
        const SizedBox(height: 16),
        Text(title, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(body, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
        if (action != null) ...[const SizedBox(height: 20), action!],
      ]),
    );
  }
}

class _NumberedLines extends StatelessWidget {
  const _NumberedLines(this.lines);
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (final (i, l) in lines.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(radius: 10, child: Text('${i + 1}', style: theme.textTheme.labelSmall)),
            const SizedBox(width: 8),
            Expanded(child: Text(l, style: theme.textTheme.bodyMedium)),
          ]),
        ),
    ]);
  }
}

/// 有編號的說明卡。
class _StepCard extends StatelessWidget {
  const _StepCard({required this.leading, required this.title, required this.body});
  final Widget leading;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            leading,
            const SizedBox(width: gap),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(body, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key, required this.os});
  final String os;
  @override
  Widget build(BuildContext context) {
    final items = checklistFor(os);
    final name = os == 'android' ? 'Android' : os == 'macos' ? 'Mac' : os;
    return _Page(children: [
      Text('連不上的時候', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 4),
      Text('照順序檢查，已依 $name 排好。也可以在「我的電腦」按「診斷」，App 會自己找出卡在哪一步。',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
      const SizedBox(height: 16),
      for (final (i, item) in items.indexed)
        _StepCard(
          leading: CircleAvatar(radius: 16, child: Text('${i + 1}', style: const TextStyle(fontWeight: FontWeight.w700))),
          title: item.title,
          body: item.detail,
        ),
    ]);
  }
}

class WorkshopPage extends StatefulWidget {
  const WorkshopPage({super.key, required this.hosts, required this.onQr});
  final List<HostEntry> hosts;
  final void Function(HostEntry) onQr;
  @override
  State<WorkshopPage> createState() => _WorkshopPageState();
}

class _WorkshopPageState extends State<WorkshopPage> {
  static const _steps = [
    ('被控制的電腦', '插電、關自動睡眠、TailRemote 開著；Mac 要有「螢幕錄製」和「輔助使用」權限。'),
    ('每台都按「診斷」', '全部綠燈再上台。電腦上也可以跑 npm run doctor -- --all --redact，結果可以直接投影。'),
    ('示範手機', 'Tailscale Connected、私人 DNS 關閉、其他 VPN 關閉。'),
    ('備案', '手機還是不行：主機開直連模式，改連 http://100.x.x.x:7444；再不行就用 Mac 示範。'),
    ('隱私', '投影前關通知、收起私人視窗；QR code 只給自己的裝置掃，tailnet 外的人掃了也連不上。'),
  ];
  final _done = <int>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _Page(children: [
      Text('工作坊', style: theme.textTheme.headlineSmall),
      const SizedBox(height: 4),
      Text('上台前 30 分鐘逐項打勾。', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
      SectionTitle('檢查清單', trailing: Text('${_done.length}／${_steps.length}', style: theme.textTheme.labelLarge)),
      Card(
        child: Column(children: [
          for (final (i, (t, d)) in _steps.indexed)
            CheckboxListTile(
              value: _done.contains(i),
              onChanged: (v) => setState(() => v == true ? _done.add(i) : _done.remove(i)),
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(t, style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.onSurface)),
              subtitle: Text(d),
            ),
        ]),
      ),
      const SectionTitle('給觀眾掃的 QR code'),
      if (widget.hosts.isEmpty) const _EmptyState(icon: Icons.qr_code_2, title: '還沒有主機', body: '先到「我的電腦」新增主機。'),
      for (final h in widget.hosts)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              leading: const IconBadge(icon: Icons.qr_code_2, size: 38),
              title: Text(h.name),
              subtitle: Text(h.host, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => widget.onQr(h),
            ),
          ),
        ),
    ]);
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget item(IconData icon, String title, String body) => _StepCard(leading: IconBadge(icon: icon, size: 38), title: title, body: body);
    return _Page(children: [
      const SizedBox(height: 8),
      Center(child: IconBadge(icon: Icons.sensor_door_outlined, size: 80)),
      const SizedBox(height: 12),
      Center(child: Text('RemoGate 遙控門', style: theme.textTheme.headlineSmall)),
      Center(child: Text('版本 $appVersion', style: theme.textTheme.bodySmall)),
      const SizedBox(height: 20),
      item(Icons.cast_connected, '這是什麼', 'TailRemote 的非官方連線 App：記住每台電腦的網址、一步步診斷為什麼連不上，'
          '然後在 App 裡打開 TailRemote 主機自己的遠端桌面畫面。遠端畫面、鍵盤、滑鼠都由 TailRemote 主機處理。'),
      item(Icons.privacy_tip_outlined, '隱私', '主機清單、巨集、連線紀錄只存在這台裝置；App 不存 token、不收集任何資料、沒有自己的伺服器。'),
      item(Icons.gavel_outlined, '授權：GNU AGPL-3.0', '你可以自由使用、修改、散布，但散布修改版時也要用同樣授權並提供原始碼。'),
      const SizedBox(height: 4),
      OutlinedButton.icon(
        onPressed: () => launchUrl(Uri.parse(sourceUrl), mode: LaunchMode.externalApplication),
        icon: const Icon(Icons.code),
        label: const Text('看原始碼'),
      ),
      const SizedBox(height: 20),
      Text('TailRemote 是 Lewis Orton 的專案；Tailscale 是 Tailscale Inc. 的商標。本專案與兩者皆無關聯。',
          textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
    ]);
  }
}

String formatWhen(DateTime t) {
  final now = DateTime.now();
  final d = now.difference(t);
  String two(int n) => n.toString().padLeft(2, '0');
  final hm = '${two(t.hour)}:${two(t.minute)}';
  if (d.inMinutes < 1) return '剛剛';
  if (d.inHours < 1) return '${d.inMinutes} 分鐘前';
  if (t.year == now.year && t.month == now.month && t.day == now.day) return '今天 $hm';
  final y = now.subtract(const Duration(days: 1));
  if (t.year == y.year && t.month == y.month && t.day == y.day) return '昨天 $hm';
  return '${t.month}/${t.day} $hm';
}

String formatDuration(int seconds) {
  if (seconds < 60) return '$seconds 秒';
  if (seconds < 3600) return '${seconds ~/ 60} 分鐘';
  return '${seconds ~/ 3600} 小時 ${(seconds % 3600) ~/ 60} 分';
}
