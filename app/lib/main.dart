// SPDX-License-Identifier: AGPL-3.0-only
// RemoGate：TailRemote 的非官方連線 App（Android／macOS）。
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'src/checklist.dart';
import 'src/hosts.dart';
import 'src/probe.dart';
import 'src/store.dart';
import 'src/viewer_page.dart';

const appVersion = '0.3.0';
const sourceUrl = 'https://github.com/Moksa1123/tailremote-app';

void main() => runApp(const RemoGateApp());

class RemoGateApp extends StatelessWidget {
  const RemoGateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RemoGate',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(colorSchemeSeed: const Color(0xff0284c7), useMaterial3: true),
      darkTheme: ThemeData(colorSchemeSeed: const Color(0xff0284c7), brightness: Brightness.dark, useMaterial3: true),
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
        title: const Text('刪除主機'),
        content: Text('要從清單刪除「${e.name}」嗎？（不會動到那台電腦）'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('取消')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('刪除')),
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
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (ctx, scroll) => ListView(controller: scroll, padding: const EdgeInsets.all(16), children: [
          Row(children: [
            Text('連線紀錄', style: Theme.of(ctx).textTheme.titleLarge),
            const Spacer(),
            if (_history.isNotEmpty)
              TextButton(
                onPressed: () async {
                  await _historyStore.clear();
                  await _loadHistory();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('清除'),
              ),
          ]),
          const Text('只存在這台裝置，最多 $historyLimit 筆。'),
          const SizedBox(height: 8),
          if (_history.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('還沒有紀錄。', textAlign: TextAlign.center)),
          for (final r in _history)
            ListTile(
              leading: Icon(r.rescue ? Icons.health_and_safety_outlined : Icons.desktop_windows),
              title: Text(r.name),
              subtitle: Text('${formatWhen(r.at)}・${formatDuration(r.seconds)}${r.rescue ? '・DNS 救援模式' : ''}'),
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
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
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
        backgroundColor: Colors.white,
        title: Text('掃碼操作「${e.name}」', style: const TextStyle(color: Colors.black)),
        content: SizedBox(
          width: 320,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            QrImageView(data: e.viewerUri.toString(), size: 280, backgroundColor: Colors.white),
            SelectableText(e.viewerUri.toString(), style: const TextStyle(color: Colors.black87, fontSize: 12)),
            const SizedBox(height: 8),
            const Text('1. 手機先打開 Tailscale\n2. 相機掃上面的 QR code（用瀏覽器開）\n3. 或在手機的 RemoGate 新增這個網址',
                style: TextStyle(color: Colors.black87)),
          ]),
        ),
        actions: [
          TextButton(
            onPressed: () => Clipboard.setData(ClipboardData(text: e.viewerUri.toString())),
            child: const Text('複製網址'),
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
      (Icons.computer, '我的電腦'),
      (Icons.help_outline, '連不上？'),
      (Icons.co_present, '工作坊'),
      (Icons.info_outline, '關於'),
    ];
    // 平板、Mac 視窗夠寬時改用側邊導覽列。
    final wide = MediaQuery.of(context).size.width >= 720;
    return Scaffold(
      appBar: AppBar(
        title: const Text('RemoGate 遙控門'),
        actions: [
          if (_tab == 0) IconButton(tooltip: '連線紀錄', onPressed: _showHistory, icon: const Icon(Icons.history)),
          if (_tab == 0) IconButton(tooltip: '全部重新檢查', onPressed: _checkAll, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: wide
          ? Row(children: [
              NavigationRail(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                labelType: NavigationRailLabelType.all,
                destinations: [for (final (i, l) in dests) NavigationRailDestination(icon: Icon(i), label: Text(l))],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: pages[_tab]),
            ])
          : pages[_tab],
      floatingActionButton: _tab == 0
          ? FloatingActionButton.extended(onPressed: _addHost, icon: const Icon(Icons.add), label: const Text('新增電腦'))
          : null,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _tab,
              onDestinationSelected: (i) => setState(() => _tab = i),
              destinations: [for (final (i, l) in dests) NavigationDestination(icon: Icon(i), label: l)],
            ),
    );
  }

  Widget _hostsPage() {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    if (_hosts.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('清單是空的。\n按右下角「新增電腦」，貼上被控制電腦的 TailRemote 網址\n（像 https://my-pc.example-tailnet.ts.net:7443）。',
              textAlign: TextAlign.center),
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
        // 平板／寬視窗：卡片排成多欄。
        final cols = (c.maxWidth / 420).floor().clamp(1, 3);
        if (cols == 1) {
          return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96), children: [for (final e in _hosts) card(e)]);
        }
        final w = (c.maxWidth - 24 - (cols - 1) * 8) / cols;
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
          child: Wrap(spacing: 8, runSpacing: 8, children: [for (final e in _hosts) SizedBox(width: w, child: card(e))]),
        );
      }),
    );
  }
}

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
    final r = report;
    final Color dot;
    final String status;
    if (checking) {
      dot = Colors.amber;
      status = '檢查中…';
    } else if (r == null) {
      dot = Colors.grey;
      status = '尚未檢查';
    } else if (r.reachable && !r.hasFailure) {
      dot = Colors.green;
      status = '連得到${r.latencyMs != null ? '（${r.latencyMs} ms）' : ''}';
    } else {
      dot = Colors.red;
      status = r.verdict;
    }
    final s = r?.summary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Expanded(child: Text(entry.name, style: Theme.of(context).textTheme.titleMedium)),
            Chip(label: Text(entry.isDirect ? '直連' : 'Tailscale'), visualDensity: VisualDensity.compact),
          ]),
          const SizedBox(height: 4),
          Text(entry.viewerUri.toString(), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(status),
          if (s != null)
            Text(
              [
                if (s.version != null) 'TailRemote ${s.version}',
                if (s.platform != null) s.platform!,
                if (s.codecs.isNotEmpty) s.codecs.join('/'),
                if (s.updateAvailable != null) '可更新到 ${s.updateAvailable}',
              ].join('・'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (lastConnected != null) Text('上次連線：${formatWhen(lastConnected!)}', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            FilledButton.icon(onPressed: onOpen, icon: const Icon(Icons.desktop_windows), label: const Text('開啟遠端桌面')),
            OutlinedButton(onPressed: onDiagnose, child: const Text('診斷')),
            OutlinedButton(onPressed: onQr, child: const Text('QR')),
            TextButton(onPressed: onDelete, child: const Text('刪除')),
          ]),
        ]),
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
    final r = report;
    IconData icon(CheckState s) => switch (s) {
          CheckState.ok => Icons.check_circle,
          CheckState.warn => Icons.warning_amber,
          CheckState.fail => Icons.cancel,
          CheckState.info => Icons.info,
        };
    Color color(CheckState s) => switch (s) {
          CheckState.ok => Colors.green,
          CheckState.warn => Colors.orange,
          CheckState.fail => Colors.red,
          CheckState.info => Colors.blue,
        };
    return ListView(controller: scroll, padding: const EdgeInsets.all(16), children: [
      Text('診斷「${entry.name}」', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      if (r == null) const Text('還沒檢查過。'),
      if (r != null) ...[
        Card(
          color: Theme.of(context).colorScheme.secondaryContainer,
          child: Padding(padding: const EdgeInsets.all(12), child: Text(r.verdict)),
        ),
        for (final s in r.steps)
          ListTile(
            leading: Icon(icon(s.state), color: color(s.state)),
            title: Text(s.title),
            subtitle: s.detail.isEmpty ? null : Text(s.detail),
          ),
      ],
      const SizedBox(height: 8),
      FilledButton(onPressed: onRetry, child: const Text('重新診斷')),
    ]);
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
    return AlertDialog(
      title: const Text('新增要控制的電腦'),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: _name, maxLength: 40, decoration: const InputDecoration(labelText: '名稱（例如：家裡的桌機）')),
          TextField(
            controller: _host,
            autocorrect: false,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(labelText: 'TailRemote 網址', hintText: 'my-pc.example-tailnet.ts.net'),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 8),
          const Text('在被控制的電腦打開 TailRemote，複製它顯示的 https 網址。不能用 100.x IP 開 https；'
              '手機查不到名稱時，可以改填直連網址 http://100.x.x.x:7444（主機要先開直連模式）。',
              style: TextStyle(fontSize: 12)),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_error!, style: const TextStyle(color: Colors.red))),
          for (final w in _warnings)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('⚠ $w', style: const TextStyle(color: Colors.orange))),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('取消')),
        FilledButton(onPressed: _submit, child: Text(_pending != null ? '確定加入' : '加入')),
      ],
    );
  }
}

class HelpPage extends StatelessWidget {
  const HelpPage({super.key, required this.os});
  final String os;
  @override
  Widget build(BuildContext context) {
    final items = checklistFor(os);
    return ListView(padding: const EdgeInsets.all(12), children: [
      Padding(
        padding: const EdgeInsets.all(8),
        child: Text('連不上的時候，照順序檢查（已依 ${os == 'android' ? 'Android' : os == 'macos' ? 'Mac' : os} 排好）',
            style: Theme.of(context).textTheme.titleMedium),
      ),
      for (var i = 0; i < items.length; i++)
        Card(child: ListTile(leading: CircleAvatar(child: Text('${i + 1}')), title: Text(items[i].title), subtitle: Text(items[i].detail))),
    ]);
  }
}

class WorkshopPage extends StatelessWidget {
  const WorkshopPage({super.key, required this.hosts, required this.onQr});
  final List<HostEntry> hosts;
  final void Function(HostEntry) onQr;
  @override
  Widget build(BuildContext context) {
    const steps = [
      ('被控制的電腦', '插電、關自動睡眠、TailRemote 開著；Mac 要有「螢幕錄製」和「輔助使用」權限。'),
      ('每台都按「診斷」', '全部綠燈再上台。電腦上也可以跑 npm run doctor -- --all --redact，結果可以直接投影。'),
      ('示範手機', 'Tailscale Connected、私人 DNS 關閉、其他 VPN 關閉。'),
      ('備案', '手機還是不行：主機開直連模式，改連 http://100.x.x.x:7444；再不行就用 Mac 示範。'),
      ('隱私', '投影前關通知、收起私人視窗；QR code 只給自己的裝置掃，tailnet 外的人掃了也連不上。'),
    ];
    return ListView(padding: const EdgeInsets.all(12), children: [
      Text('上台前 30 分鐘檢查', style: Theme.of(context).textTheme.titleMedium),
      for (final (t, d) in steps) Card(child: ListTile(leading: const Icon(Icons.check_box_outline_blank), title: Text(t), subtitle: Text(d))),
      const SizedBox(height: 12),
      Text('給觀眾看的 QR code', style: Theme.of(context).textTheme.titleMedium),
      if (hosts.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('先到「我的電腦」新增主機。')),
      for (final h in hosts)
        Card(child: ListTile(leading: const Icon(Icons.qr_code_2), title: Text(h.name), subtitle: Text(h.viewerUri.toString()), onTap: () => onQr(h))),
    ]);
  }
}

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});
  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('RemoGate 遙控門 $appVersion', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 8),
      const Text('TailRemote 的非官方連線 App：記住每台電腦的網址、一步步診斷為什麼連不上，'
          '然後在 App 裡打開 TailRemote 主機自己的遠端桌面畫面。遠端畫面、鍵盤、滑鼠都由 TailRemote 主機處理。'),
      const SizedBox(height: 12),
      const Text('隱私：主機清單只存在這台裝置；App 不存 token、不收集任何資料、沒有自己的伺服器。'),
      const SizedBox(height: 12),
      const Text('授權：GNU AGPL-3.0。你可以自由使用、修改、散布，但散布修改版時也要用同樣授權並提供原始碼。'),
      TextButton.icon(
        onPressed: () => launchUrl(Uri.parse(sourceUrl), mode: LaunchMode.externalApplication),
        icon: const Icon(Icons.code),
        label: const Text('原始碼'),
      ),
      const SizedBox(height: 12),
      const Text('TailRemote 是 Lewis Orton 的專案；Tailscale 是 Tailscale Inc. 的商標。本專案與兩者皆無關聯。',
          style: TextStyle(fontSize: 12)),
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
