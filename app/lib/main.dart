// SPDX-License-Identifier: AGPL-3.0-only
// Moksa Remote：TailRemote 的非官方連線 App（Android／macOS）。
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'l10n/app_localizations.dart';
import 'src/checklist.dart';
import 'src/computers_model.dart';
import 'src/hosts.dart';
import 'src/mouse_settings.dart';
import 'src/theme.dart';
import 'src/ui/app_theme.dart';
import 'src/ui/computers_page.dart';
import 'src/ui/locale.dart';
import 'src/ui/mouse_settings_page.dart';

const appVersion = '0.3.0';
const sourceUrl = 'https://github.com/Moksa1123/tailremote-app';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MouseSettings.instance.load(); // 讀完會通知連線畫面，不必等
  runApp(const RemoGateApp());
}

class RemoGateApp extends StatefulWidget {
  const RemoGateApp({super.key, this.model});

  /// 測試可以注入假的資料來源。
  final ComputersModel? model;

  @override
  State<RemoGateApp> createState() => _RemoGateAppState();
}

class _RemoGateAppState extends State<RemoGateApp> {
  late final ComputersModel _model = widget.model ?? ComputersModel();

  @override
  void initState() {
    super.initState();
    if (widget.model == null) _model.load();
  }

  @override
  void dispose() {
    if (widget.model == null) _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => L10n.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: appLocale,
      supportedLocales: const [appLocale],
      localizationsDelegates: appLocalizationsDelegates,
      themeMode: ThemeMode.system, // 跟著系統自動切換深淺色（北鼻 2026-12-18）
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      home: Builder(
        builder: (context) => ComputersPage(
          model: _model,
          onOpenHelp: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => Scaffold(appBar: AppBar(), body: HelpPage(os: Platform.operatingSystem)),
          )),
          onOpenSettings: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SettingsPage(model: _model))),
        ),
      ),
    );
  }
}

/// 暫時的設定頁（第五階段重做）：講者工具、關於。
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.model});
  final ComputersModel model;

  @override
  Widget build(BuildContext context) {
    final l = L10n.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.navSettings)),
      body: ListView(children: [
        ListTile(
          leading: const Icon(Icons.mouse_outlined),
          title: Text(l.mouseSettingsTitle),
          subtitle: Text(l.mouseSettingsSubtitle),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const MouseSettingsPage())),
        ),
        ListTile(
          leading: const Icon(Icons.co_present_rounded),
          title: const Text('講者工具'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => Scaffold(appBar: AppBar(), body: WorkshopPage(hosts: model.hosts)),
          )),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline_rounded),
          title: const Text('關於'),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => Scaffold(appBar: AppBar(), body: const AboutPage()),
          )),
        ),
      ]),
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
  const _EmptyState({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title, body;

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
        Text(body, textAlign: TextAlign.center, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),      ]),
    );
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
  const WorkshopPage({super.key, required this.hosts});
  final List<HostEntry> hosts;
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
      const SectionTitle('給觀眾掃的 QR code（在清單按「⋯」›「QR code」）'),
      if (widget.hosts.isEmpty) const _EmptyState(icon: Icons.qr_code_2, title: '還沒有電腦', body: '先到「我的電腦」新增電腦。'),
      for (final h in widget.hosts)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Card(
            child: ListTile(
              leading: const IconBadge(icon: Icons.qr_code_2, size: 38),
              title: Text(h.name),
              subtitle: Text(h.host, maxLines: 1, overflow: TextOverflow.ellipsis),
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
      Center(child: Text('Moksa Remote', style: theme.textTheme.headlineSmall)),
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
