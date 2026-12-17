// SPDX-License-Identifier: AGPL-3.0-only
// 連線診斷：一步一步檢查 Tailscale、系統 DNS、MagicDNS、TLS、主機網頁與狀態。
// 只送 DNS 查詢和 GET 請求，不改任何設定、不送 token。
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'hosts.dart';
import 'magicdns.dart';

enum CheckState { ok, warn, fail, info }

class ProbeStep {
  const ProbeStep(this.state, this.title, [this.detail = '']);
  final CheckState state;
  final String title;
  final String detail;
}

class HostSummary {
  const HostSummary({this.version, this.platform, this.connections, this.codecs = const [], this.updateAvailable});
  final String? version;
  final String? platform;
  final int? connections;
  final List<String> codecs;
  final String? updateAvailable;
}

class ProbeReport {
  ProbeReport(this.entry);
  final HostEntry entry;
  final List<ProbeStep> steps = [];
  bool reachable = false;
  int? latencyMs;
  String verdict = '';
  HostSummary? summary;

  /// 只有用 DNS 救援模式才連得上（Android）。
  bool rescue = false;

  bool get hasFailure => steps.any((s) => s.state == CheckState.fail);

  /// 卡片上的整體狀態。
  CheckState get overall => !reachable
      ? CheckState.fail
      : rescue || hasFailure
          ? CheckState.warn
          : CheckState.ok;

  /// 卡片上的一行狀態文字（完整說明在診斷頁）。
  String get headline => switch (overall) {
        CheckState.ok => latencyMs != null ? '可以連線・$latencyMs ms' : '可以連線',
        CheckState.warn => rescue ? '可以連線・DNS 救援模式' : '可以連線，但有警告',
        _ => '連不上',
      };
}

const _timeout = Duration(seconds: 6);

/// 這台裝置上有沒有 100.64.0.0/10 的位址（Tailscale 的 tun/utun 介面）。
Future<bool> hasTailscaleInterface() async {
  try {
    final ifaces = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
    return ifaces.any((i) => i.addresses.any((a) => isTailscaleIpv4(a.address)));
  } catch (_) {
    return false;
  }
}

Future<ProbeReport> runProbe(HostEntry entry) async {
  final r = ProbeReport(entry);
  final ts = await hasTailscaleInterface();
  r.steps.add(ts
      ? const ProbeStep(CheckState.ok, '這台裝置的 Tailscale 已連線')
      : const ProbeStep(CheckState.fail, '找不到 Tailscale 的網路介面', '打開 Tailscale App，確認是 Connected；手機一次只能開一個 VPN，其他 VPN 要先關。'));

  if (entry.isDirect) {
    await _probeDirect(r);
  } else {
    await _probeTailscale(r, ts);
  }
  return r;
}

Future<void> _probeDirect(ProbeReport r) async {
  final e = r.entry;
  final sw = Stopwatch()..start();
  try {
    final res = await _get(e.viewerUri.replace(path: '/api/status'));
    r.latencyMs = sw.elapsedMilliseconds;
    if (res.status == 401) {
      r.steps.add(const ProbeStep(CheckState.ok, '主機的直連模式有開，需要 token（正常）', '開啟後在主機的登入畫面輸入 token。'));
      r.reachable = true;
    } else if (res.status == 200) {
      r.steps.add(const ProbeStep(CheckState.ok, '主機的直連模式有回應'));
      r.reachable = true;
    } else if (res.status == 403) {
      r.steps.add(const ProbeStep(CheckState.fail, '主機回 403', '直連模式可能沒開：在主機上切到「LAN / VPN 直連」。'));
    } else {
      r.steps.add(ProbeStep(CheckState.warn, '主機回 HTTP ${res.status}'));
    }
  } catch (err) {
    r.steps.add(ProbeStep(CheckState.fail, '連不上 ${e.host}:${e.port}', '主機的直連模式沒開、防火牆擋住，或 IP 不對。（$err）'));
  }
  r.verdict = r.reachable ? '可以連（直連模式）' : '直連連不上，檢查主機是否開了直連模式';
}

Future<void> _probeTailscale(ProbeReport r, bool tsUp) async {
  final e = r.entry;

  // 1. 系統 DNS（WebView 用的就是這個）
  InternetAddress? sysAddr;
  try {
    final list = await InternetAddress.lookup(e.host, type: InternetAddressType.IPv4).timeout(_timeout);
    if (list.isNotEmpty) sysAddr = list.first;
  } catch (_) {}
  r.steps.add(sysAddr != null
      ? ProbeStep(CheckState.ok, '系統 DNS 查得到', sysAddr.address)
      : const ProbeStep(CheckState.fail, '系統 DNS 查不到這個名稱'));

  // 2. 直接問 MagicDNS
  final magic = await queryMagicDns(e.host);
  final magicAddr = magic.isEmpty ? null : magic.first;
  r.steps.add(magicAddr != null
      ? ProbeStep(CheckState.ok, 'MagicDNS 查得到', magicAddr.address)
      : const ProbeStep(CheckState.warn, '直接問 MagicDNS 沒有回答', 'Tailscale 沒開、tailnet 沒啟用 MagicDNS，或名稱打錯。'));

  final addr = sysAddr ?? magicAddr;
  if (addr == null) {
    r.verdict = tsUp ? '查不到這台主機：確認名稱、同一個 tailnet，以及 Tailscale 的「Use Tailscale DNS」有開' : '先打開這台裝置的 Tailscale';
    return;
  }

  // 3. TLS：用名稱做 SNI 與憑證驗證（就算系統 DNS 壞了，也能用 MagicDNS 的 IP 驗主機）
  final sw = Stopwatch()..start();
  try {
    final raw = await Socket.connect(addr, e.port, timeout: _timeout);
    final secure = await SecureSocket.secure(raw, host: e.host).timeout(_timeout);
    r.latencyMs = sw.elapsedMilliseconds;
    final cert = secure.peerCertificate;
    r.steps.add(ProbeStep(CheckState.ok, 'TLS 憑證有效', cert == null ? '' : '到期 ${cert.endValidity.toLocal().toString().split(' ').first}'));
    secure.destroy();
  } on HandshakeException catch (err) {
    r.steps.add(ProbeStep(CheckState.fail, 'TLS 憑證驗證失敗', '$err'));
    r.verdict = '憑證有問題：主機的 Tailscale HTTPS 憑證可能還沒簽好，或名稱不對';
    return;
  } catch (err) {
    r.steps.add(ProbeStep(CheckState.fail, '連不上 ${e.port} 埠', '主機的 TailRemote 沒開、睡著，或 Tailscale Serve 沒啟用。（$err）'));
    r.verdict = '主機沒有回應：確認被控制的電腦醒著、TailRemote 開著';
    return;
  }

  if (sysAddr == null) {
    r.steps.add(const ProbeStep(CheckState.info, '主機本身是好的', '用 MagicDNS 的位址連得上而且憑證正確，只差這台裝置的 DNS。'));
    if (Platform.isAndroid) {
      r.reachable = true; // App 內有 DNS 救援模式，可以直接開
      r.rescue = true;
      r.steps.add(const ProbeStep(CheckState.ok, 'App 可以用「DNS 救援模式」連線', '按「連線」時 App 會自己用 MagicDNS 找主機，不必改手機設定。'));
      r.verdict = '可以連（DNS 救援模式）。這台裝置的 DNS 把 MagicDNS 繞過了——App 內沒關係，但手機瀏覽器會打不開；要根治請關「私人 DNS」或其他 VPN。';
    } else {
      r.verdict = '主機正常，是這台裝置的 DNS 設定把 MagicDNS 繞過了。請關掉其他 VPN／DNS 軟體後再試，或改用直連模式。';
    }
    return;
  }

  // 4. 主機網頁與狀態（GET 不需要同源）
  try {
    final icon = await _get(e.viewerUri.replace(path: '/icon.svg', query: 'probe=${DateTime.now().millisecondsSinceEpoch}'));
    if (icon.status == 200) {
      r.steps.add(const ProbeStep(CheckState.ok, 'TailRemote 網頁有回應'));
      r.reachable = true;
    } else if (icon.status == 403) {
      r.steps.add(const ProbeStep(CheckState.fail, '主機回 403', '連線不是從 tailnet 進來（例如走了別的 VPN），或 ACL 沒放行 tcp:7443。'));
    } else {
      r.steps.add(ProbeStep(CheckState.warn, 'GET /icon.svg 回 ${icon.status}'));
    }
    final st = await _get(e.viewerUri.replace(path: '/api/status'));
    if (st.status == 200) {
      final d = jsonDecode(st.body);
      if (d is Map) {
        final u = d['update'] is Map ? d['update'] as Map : const {};
        r.summary = HostSummary(
          version: u['current']?.toString(),
          platform: d['platform']?.toString(),
          connections: d['connections'] is int ? d['connections'] as int : null,
          codecs: (d['codecs'] is List) ? (d['codecs'] as List).map((c) => '$c').toList() : const [],
          updateAvailable: u['state'] == 'available' ? u['available']?.toString() : null,
        );
        if (d['screenRecording'] == false) r.steps.add(const ProbeStep(CheckState.fail, '主機沒有「螢幕錄製」權限', '連上也會是黑畫面，要在主機上允許。'));
        if (d['accessibility'] == false) r.steps.add(const ProbeStep(CheckState.warn, '主機沒有「輔助使用」權限', '看得到畫面但不能操作。'));
      }
    }
  } catch (err) {
    r.steps.add(ProbeStep(CheckState.fail, 'HTTPS 請求失敗', '$err'));
  }
  r.verdict = r.reachable && !r.hasFailure ? '可以連' : '有項目失敗，照上面的提示檢查';
}

class _Res {
  _Res(this.status, this.body);
  final int status;
  final String body;
}

Future<_Res> _get(Uri uri) async {
  final client = HttpClient()
    ..connectionTimeout = _timeout
    ..findProxy = ((_) => 'DIRECT')
    ..userAgent = 'RemoGate';
  try {
    final req = await client.getUrl(uri).timeout(_timeout);
    req.followRedirects = false;
    final res = await req.close().timeout(_timeout);
    final body = await res.transform(utf8.decoder).join().timeout(_timeout);
    return _Res(res.statusCode, body.length > 512 * 1024 ? '' : body);
  } finally {
    client.close(force: true);
  }
}
