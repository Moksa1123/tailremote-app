// SPDX-License-Identifier: AGPL-3.0-only
// DNS 救援模式（Android）：手機的系統 DNS 查不到 tailnet 名稱（私人 DNS、其他 VPN…）時，
// App 在 127.0.0.1 開一個只給自己 WebView 用的 HTTP CONNECT 代理：
//   WebView ──CONNECT 主機名稱:7443──▶ 本機代理 ──TCP──▶ MagicDNS 查到的 100.x IP:7443
// 代理只轉送位元組，不解開 TLS；憑證仍由 WebView 用完整主機名稱驗證。
// 只接受「這一台主機、這一個埠」的 CONNECT，其他一律 403；只綁 loopback，不對外開放。
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';

import 'magicdns.dart';

const _channel = MethodChannel('remogate/webview_proxy');

/// 解析 CONNECT 請求的第一行，回傳 (host, port)；格式不對回 null。
(String, int)? parseConnectLine(String line) {
  final m = RegExp(r'^CONNECT ([A-Za-z0-9.\-]+):(\d{1,5}) HTTP/1\.[01]$').firstMatch(line.trim());
  if (m == null) return null;
  final port = int.parse(m.group(2)!);
  if (port < 1 || port > 65535) return null;
  return (m.group(1)!.toLowerCase(), port);
}

class DnsRescueProxy {
  DnsRescueProxy({required this.host, required this.port, required this.target});

  final String host;
  final int port;
  final InternetAddress target;
  ServerSocket? _server;
  final _sockets = <Socket>{};

  int get localPort => _server!.port;

  /// 系統 DNS 查不到、但 MagicDNS 查得到時，回傳 MagicDNS 的位址；否則回 null（不需要救援）。
  static Future<InternetAddress?> needed(String host) async {
    try {
      final r = await InternetAddress.lookup(host, type: InternetAddressType.IPv4).timeout(const Duration(seconds: 3));
      if (r.isNotEmpty) return null;
    } catch (_) {}
    final magic = await queryMagicDns(host);
    return magic.isEmpty ? null : magic.first;
  }

  Future<bool> start() async {
    _server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    _server!.listen(_handle);
    try {
      return await _channel.invokeMethod<bool>('set', {'port': localPort}) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod('clear');
    } catch (_) {}
    for (final s in _sockets.toList()) {
      s.destroy();
    }
    await _server?.close();
  }

  void _handle(Socket client) {
    _sockets.add(client);
    final header = BytesBuilder(copy: false);
    Socket? upstream;
    var connecting = false;
    late StreamSubscription<Uint8List> sub;

    void closeAll() {
      _sockets.remove(client);
      client.destroy();
      if (upstream != null) {
        _sockets.remove(upstream);
        upstream!.destroy();
      }
    }

    sub = client.listen((data) async {
      if (upstream != null) {
        upstream!.add(data);
        return;
      }
      if (connecting) {
        header.add(data); // 連線建立前到的資料先暫存
        return;
      }
      header.add(data);
      final bytes = header.toBytes();
      final end = _indexOfHeaderEnd(bytes);
      if (end < 0) {
        if (bytes.length > 8192) closeAll();
        return;
      }
      final firstLine = latin1.decode(bytes.sublist(0, bytes.indexOf(13).clamp(0, bytes.length)));
      final target = parseConnectLine(firstLine);
      if (target == null || target.$1 != host || target.$2 != port) {
        client.add(latin1.encode('HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\nConnection: close\r\n\r\n'));
        await client.flush().catchError((_) {});
        closeAll();
        return;
      }
      connecting = true;
      sub.pause();
      try {
        final up = await Socket.connect(this.target, port, timeout: const Duration(seconds: 8));
        upstream = up;
        _sockets.add(up);
        client.add(latin1.encode('HTTP/1.1 200 Connection Established\r\n\r\n'));
        final rest = header.toBytes().sublist(end);
        if (rest.isNotEmpty) up.add(rest);
        up.listen(client.add, onDone: closeAll, onError: (_) => closeAll(), cancelOnError: true);
      } catch (_) {
        client.add(latin1.encode('HTTP/1.1 502 Bad Gateway\r\nContent-Length: 0\r\nConnection: close\r\n\r\n'));
        await client.flush().catchError((_) {});
        closeAll();
        return;
      } finally {
        connecting = false;
        sub.resume();
      }
    }, onDone: closeAll, onError: (_) => closeAll(), cancelOnError: true);
  }

  static int _indexOfHeaderEnd(Uint8List b) {
    for (var i = 3; i < b.length; i++) {
      if (b[i - 3] == 13 && b[i - 2] == 10 && b[i - 1] == 13 && b[i] == 10) return i + 1;
    }
    return -1;
  }
}
