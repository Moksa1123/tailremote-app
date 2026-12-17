// SPDX-License-Identifier: AGPL-3.0-only
// 電腦清單的資料：清單、診斷結果、檢查中、連線紀錄、這台裝置的 Tailscale 狀態。
// 清單頁、雙欄、手機的詳細頁都聽同一個 model，資料一變全部跟著更新。
import 'package:flutter/foundation.dart';

import 'hosts.dart';
import 'probe.dart';
import 'store.dart';

enum TailscaleNotice { blocking, partial }

class ComputersModel extends ChangeNotifier {
  ComputersModel({HostStore? hosts, HistoryStore? history, this.probe = runProbe, this.tailscaleCheck = hasTailscaleInterface})
    : _hostStore = hosts ?? HostStore(),
      _historyStore = history ?? HistoryStore();

  final HostStore _hostStore;
  final HistoryStore _historyStore;

  /// 可替換（測試用）。
  final Future<ProbeReport> Function(HostEntry) probe;
  final Future<bool> Function() tailscaleCheck;

  List<HostEntry> hosts = [];
  final Map<String, ProbeReport> reports = {};
  final Set<String> checking = {};
  List<ConnectionRecord> history = [];
  bool loaded = false;

  /// null＝還不知道。
  bool? tailscaleUp;

  /// 使用者關掉了「部分連得上」的說明卡（只到 App 關掉為止）。
  bool partialNoticeDismissed = false;

  /// 清單裡目前連得上的電腦數（跟清單狀態用同一份診斷結果）。
  int get reachableCount => hosts.where((h) => reports[h.id]?.reachable ?? false).length;

  /// 這台裝置 Tailscale 沒連上時要顯示哪種卡；null＝不顯示。
  /// - 沒有任何電腦連得上 → blocking（警示卡，要使用者去開 Tailscale）
  /// - 還有電腦連得上（例如同一個區網、備用路線）→ partial（資訊卡，可關掉），不說「連不上」免得跟清單矛盾
  TailscaleNotice? get tailscaleNotice {
    if (tailscaleUp != false) return null;
    if (reachableCount == 0) return checking.isEmpty ? TailscaleNotice.blocking : null; // 還在檢查就先不下結論，免得警示卡閃一下又換掉
    return partialNoticeDismissed ? null : TailscaleNotice.partial;
  }

  void dismissPartialNotice() {
    partialNoticeDismissed = true;
    _notify();
  }

  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> load() async {
    hosts = await _hostStore.load();
    history = await _historyStore.load();
    loaded = true;
    _notify();
    await checkAll();
  }

  HostEntry? byId(String? id) => id == null ? null : hosts.where((h) => h.id == id).firstOrNull;

  DateTime? lastConnected(String id) => history.where((r) => r.hostId == id).firstOrNull?.at;

  Future<void> check(HostEntry e) async {
    if (checking.contains(e.id)) return;
    checking.add(e.id);
    _notify();
    final r = await probe(e);
    checking.remove(e.id);
    if (hosts.any((h) => h.id == e.id)) reports[e.id] = r;
    _notify();
  }

  Future<void> checkAll() async {
    tailscaleUp = await tailscaleCheck();
    _notify();
    await Future.wait([for (final e in hosts) check(e)]);
  }

  Future<void> add(HostEntry e) async {
    hosts = [...hosts, e];
    _notify();
    await _hostStore.save(hosts);
    await check(e);
  }

  /// 刪除並回傳原本的位置（給「復原」用）。
  Future<int> remove(HostEntry e) async {
    final i = hosts.indexWhere((h) => h.id == e.id);
    if (i < 0) return -1;
    hosts = [...hosts]..removeAt(i);
    final report = reports.remove(e.id);
    if (report != null) _removed[e.id] = report;
    _notify();
    await _hostStore.save(hosts);
    return i;
  }

  final Map<String, ProbeReport> _removed = {};

  Future<void> restore(HostEntry e, int index) async {
    if (hosts.any((h) => h.id == e.id)) return;
    hosts = [...hosts]..insert(index.clamp(0, hosts.length), e);
    final report = _removed.remove(e.id);
    if (report != null) reports[e.id] = report;
    _notify();
    await _hostStore.save(hosts);
  }

  Future<void> rename(HostEntry e, String name) async {
    final n = name.trim();
    if (n.isEmpty) return;
    hosts = [
      for (final h in hosts) h.id == e.id ? HostEntry(name: n.length > 40 ? n.substring(0, 40) : n, host: h.host, port: h.port, mode: h.mode) : h,
    ];
    _notify();
    await _hostStore.save(hosts);
  }

  Future<void> reloadHistory() async {
    history = await _historyStore.load();
    _notify();
  }
}
