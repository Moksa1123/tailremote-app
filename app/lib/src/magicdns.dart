// SPDX-License-Identifier: AGPL-3.0-only
// 直接問 Tailscale 的 MagicDNS（100.100.100.100）一筆 A 記錄。
// 用途：系統 DNS 查不到、MagicDNS 查得到 → 問題在這台裝置的 DNS 設定（私人 DNS、其他 VPN…），不是主機。
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const String magicDnsServer = '100.100.100.100';

/// 組一個 DNS 查詢封包（RFC 1035），只問 A 記錄。
Uint8List buildQuery(String name, int id) {
  final b = BytesBuilder();
  b.add([id >> 8 & 0xff, id & 0xff, 0x01, 0x00, 0, 1, 0, 0, 0, 0, 0, 0]);
  for (final label in name.split('.').where((l) => l.isNotEmpty)) {
    final bytes = label.codeUnits;
    b.addByte(bytes.length);
    b.add(bytes);
  }
  b.add([0, 0, 1, 0, 1]); // root, QTYPE=A, QCLASS=IN
  return b.toBytes();
}

/// 解析回應裡的 A 記錄。格式不對回空清單。
List<InternetAddress> parseAnswers(Uint8List data, int id) {
  if (data.length < 12 || (data[0] << 8 | data[1]) != id) return const [];
  final rcode = data[3] & 0x0f;
  if (rcode != 0) return const [];
  final qd = data[4] << 8 | data[5];
  final an = data[6] << 8 | data[7];
  var pos = 12;
  int skipName(int p) {
    while (p < data.length) {
      final len = data[p];
      if (len == 0) return p + 1;
      if (len & 0xc0 == 0xc0) return p + 2;
      p += len + 1;
    }
    return data.length;
  }

  for (var i = 0; i < qd; i++) {
    pos = skipName(pos) + 4;
  }
  final out = <InternetAddress>[];
  for (var i = 0; i < an && pos < data.length; i++) {
    pos = skipName(pos);
    if (pos + 10 > data.length) break;
    final type = data[pos] << 8 | data[pos + 1];
    final rdlen = data[pos + 8] << 8 | data[pos + 9];
    pos += 10;
    if (pos + rdlen > data.length) break;
    if (type == 1 && rdlen == 4) {
      out.add(InternetAddress.fromRawAddress(Uint8List.fromList(data.sublist(pos, pos + 4))));
    }
    pos += rdlen;
  }
  return out;
}

/// 問 MagicDNS。逾時或失敗回空清單。
Future<List<InternetAddress>> queryMagicDns(String name, {Duration timeout = const Duration(seconds: 3)}) async {
  final id = Random().nextInt(0xffff);
  RawDatagramSocket? socket;
  try {
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    final completer = Completer<List<InternetAddress>>();
    socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      final dg = socket!.receive();
      if (dg == null || completer.isCompleted) return;
      completer.complete(parseAnswers(dg.data, id));
    });
    socket.send(buildQuery(name, id), InternetAddress(magicDnsServer), 53);
    return await completer.future.timeout(timeout, onTimeout: () => const []);
  } catch (_) {
    return const [];
  } finally {
    socket?.close();
  }
}
