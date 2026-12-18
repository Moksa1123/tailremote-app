// SPDX-License-Identifier: AGPL-3.0-only
// 首頁＝電腦清單（§3.1 B 案：沒有底部導覽，求助與設定在右上角）。
// <840 單欄清單（600–839 最寬 640 置中）；≥840 雙欄：左清單、右詳細（§2.1、§3.3）。
import 'dart:async' show unawaited;
import 'dart:io' show Platform;

import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/app_localizations.dart';
import '../computers_model.dart';
import '../hosts.dart';
import '../remote_input.dart' show hostOsTryFrom;
import '../unlock.dart';
import 'unlock_settings_page.dart';
import 'viewer_page.dart';
import 'add_computer.dart';
import 'app_theme.dart';
import 'computer_detail.dart';
import 'computer_row.dart';
import 'status.dart';
import 'tokens.dart';

/// 電腦 ≥ 這個數量時標題列出現搜尋（§3.2）。
const searchThreshold = 5;

class ComputersPage extends StatefulWidget {
  const ComputersPage({super.key, required this.model, required this.onOpenHelp, required this.onOpenSettings, this.viewerBuilder});
  final ComputersModel model;
  final VoidCallback onOpenHelp, onOpenSettings;

  /// 連線畫面（測試時換成假的，避免建立真的 WebView）。
  final Widget Function(HostEntry entry, String? platform)? viewerBuilder;

  @override
  State<ComputersPage> createState() => _ComputersPageState();
}

class _ComputersPageState extends State<ComputersPage> {
  ComputersModel get m => widget.model;

  /// 選取狀態用電腦 id 保存，視窗寬窄切換時保留（§3.3）。
  String? _selectedId;
  bool _searching = false;
  final _query = TextEditingController();
  final Map<String, GlobalKey> _rowKeys = {};
  Breakpoint? _lastBp;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  HostStatus _status(HostEntry e) => hostStatusOf(m.reports[e.id], checking: m.checking.contains(e.id));

  List<HostEntry> get _visible {
    final q = _query.text.trim().toLowerCase();
    if (!_searching || q.isEmpty) return m.hosts;
    return m.hosts.where((h) => h.name.toLowerCase().contains(q) || h.host.contains(q)).toList();
  }

  // ---------- 動作 ----------

  Future<void> _connect(HostEntry e) async {
    final platform = m.reports[e.id]?.summary?.platform;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => widget.viewerBuilder?.call(e, platform) ?? ViewerPage(entry: e, hostPlatform: platform),
      ),
    );
    // ViewerPage 關掉時才寫紀錄，稍等一下再讀。
    await Future.delayed(const Duration(milliseconds: 300));
    await m.reloadHistory();
  }

  Future<void> _add() async {
    final e = await showAddComputer(context, existing: m.hosts);
    if (e == null) return;
    setState(() => _selectedId = e.id);
    await m.add(e);
  }

  void _openDetailPage(HostEntry e, {bool diagnose = false}) {
    if (diagnose) m.check(e);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _DetailPage(model: m, id: e.id, onConnect: _connect, onAction: _action, onWide: (id) => setState(() => _selectedId = id)),
      ),
    );
  }

  /// 手機上點列：依狀態連線或看原因（§2.4）。
  void _tapCompact(HostEntry e) {
    if (_status(e) == HostStatus.unreachable) {
      _openDetailPage(e);
    } else {
      _connect(e);
    }
  }

  Future<void> _action(HostEntry e, ComputerAction a) async {
    switch (a) {
      case ComputerAction.connect:
        await _connect(e);
      case ComputerAction.diagnose:
        if (Breakpoint.of(context).isTwoPane) {
          setState(() => _selectedId = e.id);
          await m.check(e);
        } else {
          _openDetailPage(e, diagnose: true);
        }
      case ComputerAction.qr:
        await _showQr(e);
      case ComputerAction.rename:
        await _rename(e);
      case ComputerAction.delete:
        await _delete(e);
      case ComputerAction.password:
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => UnlockSettingsPage(hostId: e.id, name: e.name, os: hostOsTryFrom(m.reports[e.id]?.summary?.platform)),
        ));
        if (mounted) setState(() {});
    }
  }

  Future<void> _delete(HostEntry e) async {
    final l = L10n.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.deleteTitle(e.name)),
        content: Text(l.deleteBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l.actionCancel)),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error, foregroundColor: Theme.of(ctx).colorScheme.onError),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.actionDelete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    // 存的登入密碼一起刪（刪除不用驗證）；之後按「復原」電腦會回來，但密碼要重設。
    if (Platform.isAndroid) unawaited(UnlockSettings().forget(e.id));
    // 刪掉選取中的電腦時，改選下一台（§3.3）。
    final list = m.hosts;
    final i = list.indexWhere((h) => h.id == e.id);
    if (_selectedId == e.id) {
      final next = i + 1 < list.length ? list[i + 1] : (i > 0 ? list[i - 1] : null);
      _selectedId = next?.id;
    }
    final index = await m.remove(e);
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 10), // 提示 ≥8 秒（§4）
        content: Text(l.deletedSnack(e.name)),
        action: SnackBarAction(label: l.actionUndo, onPressed: () => m.restore(e, index)),
      ),
    );
  }

  Future<void> _rename(HostEntry e) async {
    final l = L10n.of(context);
    final ctrl = TextEditingController(text: e.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.renameTitle),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 40,
          decoration: InputDecoration(labelText: l.fieldName),
          onSubmitted: (v) => Navigator.pop(ctx, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.actionCancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text), child: Text(l.actionSave)),
        ],
      ),
    );
    ctrl.dispose();
    if (name != null) await m.rename(e, name);
  }

  Future<void> _showQr(HostEntry e) {
    final l = L10n.of(context);
    final url = e.viewerUri.toString();
    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.qrTitle(e.name)),
        scrollable: true,
        content: SizedBox(
          width: 320,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(Space.m),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(Radii.list)),
                child: QrImageView(data: url, size: 240, backgroundColor: Colors.white, semanticsLabel: url),
              ),
              const SizedBox(height: Space.m),
              SelectableText(url, textAlign: TextAlign.center, style: Theme.of(ctx).textTheme.bodySmall),
              const SizedBox(height: Space.m),
              Text(l.qrBody, style: Theme.of(ctx).textTheme.bodyMedium),
            ],
          ),
        ),
        actions: [
          OutlinedButton.icon(onPressed: () => copyUrl(ctx, e), icon: const Icon(Icons.copy_rounded), label: Text(l.actionCopyUrl)),
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(l.actionClose)),
        ],
      ),
    );
  }

  void _closeSearch() => setState(() {
    _searching = false;
    _query.clear();
  });

  // ---------- 版面 ----------

  /// 視窗從寬變窄時，捲到選取的那列（§3.3）。
  void _onBreakpoint(Breakpoint bp) {
    final prev = _lastBp;
    _lastBp = bp;
    if (prev != null && prev.isTwoPane && !bp.isTwoPane && _selectedId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _rowKeys[_selectedId]?.currentContext;
        if (ctx != null) Scrollable.ensureVisible(ctx, alignment: 0.3, duration: Motion.of(context, Motion.medium));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bp = Breakpoint.of(context);
    _onBreakpoint(bp);
    return ListenableBuilder(
      listenable: m,
      builder: (context, _) {
        final l = L10n.of(context);
        final twoPane = bp.isTwoPane && m.hosts.isNotEmpty;
        if (twoPane && m.byId(_selectedId) == null) _selectedId = m.hosts.first.id; // 第一次自動選第一台
        return PopScope(
          // 搜尋開著時，返回鍵先關搜尋（§2.1）。
          canPop: !_searching,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && _searching) _closeSearch();
          },
          child: Scaffold(
            appBar: _appBar(l),
            body: !m.loaded
                ? const Center(child: CircularProgressIndicator())
                : m.hosts.isEmpty
                ? _empty(l)
                : twoPane
                ? _twoPane(l, bp)
                : _singlePane(l, bp),
            floatingActionButton: !twoPane && m.hosts.isNotEmpty && !_searching
                ? FloatingActionButton.extended(onPressed: _add, icon: const Icon(Icons.add_rounded), label: Text(l.actionAddComputer))
                : null,
          ),
        );
      },
    );
  }

  PreferredSizeWidget _appBar(L10n l) {
    if (_searching) {
      return AppBar(
        leading: IconButton(tooltip: l.actionCloseSearch, icon: const Icon(Icons.arrow_back_rounded), onPressed: _closeSearch),
        title: TextField(
          controller: _query,
          autofocus: true,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(hintText: l.searchHint, border: InputBorder.none),
        ),
      );
    }
    return AppBar(
      title: Text(l.appBarTitle),
      actions: [
        if (m.hosts.length >= searchThreshold)
          IconButton(tooltip: l.actionSearch, icon: const Icon(Icons.search_rounded), onPressed: () => setState(() => _searching = true)),
        if (m.hosts.isNotEmpty) IconButton(tooltip: l.actionDiagnoseAll, icon: const Icon(Icons.refresh_rounded), onPressed: m.checkAll),
        IconButton(tooltip: l.navHelp, icon: const Icon(Icons.help_outline_rounded), onPressed: widget.onOpenHelp),
        IconButton(tooltip: l.navSettings, icon: const Icon(Icons.settings_rounded), onPressed: widget.onOpenSettings),
        const SizedBox(width: Space.xs),
      ],
    );
  }

  Widget _tailscaleCard(L10n l, TailscaleNotice notice) {
    final t = Theme.of(context).textTheme;
    if (notice == TailscaleNotice.partial) {
      // 還有電腦連得上：資訊卡（不用警示色、不搶報讀），可以關掉。
      final c = Theme.of(context).colorScheme;
      return Semantics(
        container: true,
        child: Card(
          color: c.surfaceContainerHigh,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.xs, Space.l),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusLine(text: l.tailscalePartialTitle, color: c.onSurface, icon: Icons.info_outline_rounded, style: t.titleMedium),
                      const SizedBox(height: Space.xs),
                      Text(l.tailscalePartialBody(m.reachableCount), style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant)),
                    ],
                  ),
                ),
                IconButton(tooltip: l.tailscalePartialDismiss, onPressed: m.dismissPartialNotice, icon: const Icon(Icons.close_rounded)),
              ],
            ),
          ),
        ),
      );
    }
    final w = StatusColors.of(context).warning;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Card(
        color: w.container,
        child: Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusLine(text: l.tailscaleDownTitle, color: w.onContainer, icon: Icons.vpn_lock_rounded, style: t.titleMedium),
              const SizedBox(height: Space.xs),
              Text(l.tailscaleDownBody, style: t.bodyMedium?.copyWith(color: w.onContainer)),
              const SizedBox(height: Space.m),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: w.onContainer,
                  side: BorderSide(color: w.onContainer),
                ),
                onPressed: m.checkAll,
                child: Text(l.actionRetry),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _empty(L10n l) {
    final t = Theme.of(context).textTheme;
    final c = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Space.xxl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (m.tailscaleNotice != null) ...[_tailscaleCard(l, m.tailscaleNotice!), const SizedBox(height: Space.xl)],
                ExcludeSemantics(child: Icon(Icons.add_to_queue_rounded, size: 64, color: c.onSurfaceVariant)),
                const SizedBox(height: Space.l),
                Semantics(
                  header: true,
                  child: Text(l.emptyTitle, style: t.titleLarge, textAlign: TextAlign.center),
                ),
                const SizedBox(height: Space.s),
                Text(
                  l.emptyBody,
                  style: t.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Space.xl),
                FilledButton.icon(onPressed: _add, icon: const Icon(Icons.add_rounded), label: Text(l.actionAddComputer)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 清單本體（單欄、雙欄左側共用）。
  Widget _list(L10n l, {required bool selectable, required EdgeInsets padding}) {
    final list = _visible;
    final t = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: m.checkAll,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        children: [
          if (m.tailscaleNotice != null) ...[_tailscaleCard(l, m.tailscaleNotice!), const SizedBox(height: Space.m)],
          if (_searching && list.isEmpty)
            Padding(
              padding: const EdgeInsets.all(Space.xl),
              child: Semantics(
                liveRegion: true,
                child: Text(l.searchNoResult(_query.text.trim()), style: t.bodyMedium, textAlign: TextAlign.center),
              ),
            ),
          for (final e in list)
            Padding(
              key: _rowKeys.putIfAbsent(e.id, GlobalKey.new),
              padding: const EdgeInsets.only(bottom: Space.s),
              child: ComputerRow(
                entry: e,
                report: m.reports[e.id],
                status: _status(e),
                selectable: selectable,
                selected: selectable && e.id == _selectedId,
                onTap: selectable ? () => setState(() => _selectedId = e.id) : () => _tapCompact(e),
                onFocus: selectable ? () => setState(() => _selectedId = e.id) : null,
                onConnect: _status(e).canConnect ? () => _connect(e) : null,
                onAction: (a) => _action(e, a),
              ),
            ),
        ],
      ),
    );
  }

  Widget _singlePane(L10n l, Breakpoint bp) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: Sizes.singlePaneMax),
        // 底部留給 FAB 與手勢列（viewPadding，§2.1）。
        child: _list(l, selectable: false, padding: EdgeInsets.fromLTRB(bp.pageMargin, Space.s, bp.pageMargin, 88 + bottom)),
      ),
    );
  }

  Widget _twoPane(L10n l, Breakpoint bp) {
    final t = Theme.of(context).textTheme;
    final sel = m.byId(_selectedId)!;
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: bp.listPaneWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.s),
                child: Row(
                  children: [
                    Expanded(child: Text(l.computerCount(m.hosts.length), style: t.titleSmall)),
                    FilledButton.tonalIcon(onPressed: _add, icon: const Icon(Icons.add_rounded), label: Text(l.actionAddComputer)),
                  ],
                ),
              ),
              Expanded(
                child: FocusTraversalGroup(
                  child: _list(l, selectable: true, padding: EdgeInsets.fromLTRB(Space.l, Space.xs, Space.l, Space.l + bottom)),
                ),
              ),
            ],
          ),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Sizes.detailPaneMax),
              child: FocusTraversalGroup(
                child: ComputerDetail(
                  key: ValueKey(sel.id),
                  entry: sel,
                  report: m.reports[sel.id],
                  status: _status(sel),
                  lastConnected: m.lastConnected(sel.id),
                  onConnect: () => _connect(sel),
                  onDiagnose: () => m.check(sel),
                  onAction: (a) => _action(sel, a),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 手機上的電腦詳細整頁。視窗變寬（平板分割畫面、Mac 拉寬）時自己關掉，改在雙欄選取這台（§3.3）。
class _DetailPage extends StatefulWidget {
  const _DetailPage({required this.model, required this.id, required this.onConnect, required this.onAction, required this.onWide});
  final ComputersModel model;
  final String id;
  final Future<void> Function(HostEntry) onConnect;
  final Future<void> Function(HostEntry, ComputerAction) onAction;
  final void Function(String id) onWide;

  @override
  State<_DetailPage> createState() => _DetailPageState();
}

class _DetailPageState extends State<_DetailPage> {
  bool _leaving = false;

  /// 關掉這頁。不能在 build 裡直接改別的 widget 的狀態，所以排到這一幀之後。
  void _leave({bool select = false}) {
    if (_leaving) return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (select) widget.onWide(widget.id);
      Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (Breakpoint.of(context).isTwoPane) _leave(select: true);
    return ListenableBuilder(
      listenable: widget.model,
      builder: (context, _) {
        final m = widget.model;
        final e = m.byId(widget.id);
        if (e == null) {
          _leave(); // 電腦被刪掉了
          return const Scaffold();
        }
        return Scaffold(
          appBar: AppBar(title: Text(e.name)),
          body: ComputerDetail(
            entry: e,
            report: m.reports[e.id],
            status: hostStatusOf(m.reports[e.id], checking: m.checking.contains(e.id)),
            lastConnected: m.lastConnected(e.id),
            showName: false,
            onConnect: () => widget.onConnect(e),
            onDiagnose: () => m.check(e),
            onAction: (a) => widget.onAction(e, a),
          ),
        );
      },
    );
  }
}
