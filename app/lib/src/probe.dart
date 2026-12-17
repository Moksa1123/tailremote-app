// SPDX-License-Identifier: AGPL-3.0-only
// 連線診斷：一步一步檢查 Tailscale、系統 DNS、MagicDNS、TLS、TailRemote 網頁與狀態。
// 只送 DNS 查詢和 GET 請求，不改任何設定、不送 token。
// 這裡只產生代碼（StepKind、Verdict）和技術細節；介面文字在 lib/src/ui/text.dart 依代碼查 L10n。
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'hosts.dart';
import 'magicdns.dart';

enum CheckState { ok, warn, fail, info }

/// 診斷步驟的種類。
enum StepKind {
  tailscaleUp,
  tailscaleDown,
  // 直連模式
  directNeedsToken,
  directOk,
  directOff,
  directHttpStatus,
  directUnreachable,
  // Tailscale 模式
  nameFound,
  nameNotFound,
  magicFound,
  magicNotFound,
  certOk,
  certBad,
  portClosed,
  hostFine,
  fallbackReady,
  webOk,
  webForbidden,
  webHttpStatus,
  noScreenRecording,
  noAccessibility,
  requestFailed,
}

/// 診斷的一句話結論。
enum Verdict {
  ready,
  readyDirect,
  fallback, // Android：系統 DNS 查不到，App 改走備用路線
  dnsBypassed, // macOS：電腦正常，是這台裝置的 DNS 繞過 MagicDNS
  notFound,
  tailscaleOff,
  certBad,
  noResponse,
  someFailed,
  directFail,
}

class ProbeStep {
  const ProbeStep(this.state, this.kind, [this.technical = '']);
  final CheckState state;
  final StepKind kind;

  /// 技術細節（IP、憑證到期日、HTTP 狀態、原始錯誤），只放在「詳細資料」。
  final String technical;

  ProbeStep withState(CheckState s) => ProbeStep(s, kind, technical);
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
  Verdict verdict = Verdict.someFailed;
  HostSummary? summary;

  /// 只有走備用路線（App 自己用 MagicDNS 找電腦）才連得上（Android）。
  bool rescue = false;

  bool get hasFailure => steps.any((s) => s.state == CheckState.fail);

  /// 連得上，但有需要注意的項目（例如電腦沒開螢幕錄製權限）。
  int get issueCount => steps.where((s) => s.state == CheckState.fail || s.state == CheckState.warn).length;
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
  r.steps.add(ts ? const ProbeStep(CheckState.ok, StepKind.tailscaleUp) : const ProbeStep(CheckState.fail, StepKind.tailscaleDown));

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
      r.steps.add(const ProbeStep(CheckState.ok, StepKind.directNeedsToken, 'HTTP 401'));
      r.reachable = true;
    } else if (res.status == 200) {
      r.steps.add(const ProbeStep(CheckState.ok, StepKind.directOk, 'HTTP 200'));
      r.reachable = true;
    } else if (res.status == 403) {
      r.steps.add(const ProbeStep(CheckState.fail, StepKind.directOff, 'HTTP 403'));
    } else {
      r.steps.add(ProbeStep(CheckState.warn, StepKind.directHttpStatus, 'HTTP ${res.status}'));
    }
  } catch (err) {
    r.steps.add(ProbeStep(CheckState.fail, StepKind.directUnreachable, '${e.host}:${e.port}\n$err'));
  }
  r.verdict = r.reachable ? Verdict.readyDirect : Verdict.directFail;
}

Future<void> _probeTailscale(ProbeReport r, bool tsUp) async {
  final e = r.entry;

  // 1. 系統 DNS（WebView 用的就是這個）
  InternetAddress? sysAddr;
  try {
    final list = await InternetAddress.lookup(e.host, type: InternetAddressType.IPv4).timeout(_timeout);
    if (list.isNotEmpty) sysAddr = list.first;
  } catch (_) {}
  final sysStep = r.steps.length;
  r.steps.add(sysAddr != null
      ? ProbeStep(CheckState.ok, StepKind.nameFound, sysAddr.address)
      : const ProbeStep(CheckState.fail, StepKind.nameNotFound));

  // 2. 直接問 MagicDNS
  final magic = await queryMagicDns(e.host);
  final magicAddr = magic.isEmpty ? null : magic.first;
  r.steps.add(magicAddr != null
      ? ProbeStep(CheckState.ok, StepKind.magicFound, magicAddr.address)
      : const ProbeStep(CheckState.warn, StepKind.magicNotFound));

  final addr = sysAddr ?? magicAddr;
  if (addr == null) {
    r.verdict = tsUp ? Verdict.notFound : Verdict.tailscaleOff;
    return;
  }

  // 3. TLS：用名稱做 SNI 與憑證驗證（就算系統 DNS 壞了，也能用 MagicDNS 的 IP 驗電腦）
  final sw = Stopwatch()..start();
  try {
    final raw = await Socket.connect(addr, e.port, timeout: _timeout);
    final secure = await SecureSocket.secure(raw, host: e.host).timeout(_timeout);
    r.latencyMs = sw.elapsedMilliseconds;
    final cert = secure.peerCertificate;
    r.steps.add(ProbeStep(CheckState.ok, StepKind.certOk, cert == null ? '' : cert.endValidity.toLocal().toString().split(' ').first));
    secure.destroy();
  } on HandshakeException catch (err) {
    r.steps.add(ProbeStep(CheckState.fail, StepKind.certBad, '$err'));
    r.verdict = Verdict.certBad;
    return;
  } catch (err) {
    r.steps.add(ProbeStep(CheckState.fail, StepKind.portClosed, '${e.port}\n$err'));
    r.verdict = Verdict.noResponse;
    return;
  }

  if (sysAddr == null) {
    r.steps.add(const ProbeStep(CheckState.info, StepKind.hostFine));
    if (Platform.isAndroid) {
      // App 內可以改走備用路線：「系統 DNS 查不到」改成說明，不算失敗（§2.4）。
      r.steps[sysStep] = r.steps[sysStep].withState(CheckState.info);
      r.reachable = true;
      r.rescue = true;
      r.steps.add(const ProbeStep(CheckState.ok, StepKind.fallbackReady));
      r.verdict = Verdict.fallback;
    } else {
      r.verdict = Verdict.dnsBypassed;
    }
    return;
  }

  // 4. TailRemote 網頁與狀態（GET 不需要同源）
  try {
    final icon = await _get(e.viewerUri.replace(path: '/icon.svg', query: 'probe=${DateTime.now().millisecondsSinceEpoch}'));
    if (icon.status == 200) {
      r.steps.add(const ProbeStep(CheckState.ok, StepKind.webOk));
      r.reachable = true;
    } else if (icon.status == 403) {
      r.steps.add(const ProbeStep(CheckState.fail, StepKind.webForbidden, 'HTTP 403'));
    } else {
      r.steps.add(ProbeStep(CheckState.warn, StepKind.webHttpStatus, 'GET /icon.svg → HTTP ${icon.status}'));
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
        if (d['screenRecording'] == false) r.steps.add(const ProbeStep(CheckState.fail, StepKind.noScreenRecording));
        if (d['accessibility'] == false) r.steps.add(const ProbeStep(CheckState.warn, StepKind.noAccessibility));
      }
    }
  } catch (err) {
    r.steps.add(ProbeStep(CheckState.fail, StepKind.requestFailed, '$err'));
  }
  r.verdict = r.reachable && !r.hasFailure ? Verdict.ready : Verdict.someFailed;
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
