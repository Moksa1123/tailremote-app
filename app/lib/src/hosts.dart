// SPDX-License-Identifier: AGPL-3.0-only
// 主機網址的解析、驗證與資料模型。純 Dart，不碰 Flutter，方便單元測試。
//
// 兩種模式（對應 TailRemote 主機的兩種服務方式）：
// - tailscale：https://<機器>.<tailnet>.ts.net:7443。Tailscale Serve 提供憑證，靠 tailnet 身分認證，不用 token。
// - direct：   http://<私有或 Tailscale IPv4>:7444。主機的「LAN / VPN 直連」模式，純 HTTP＋token。
//              App 不經手 token：在 WebView 裡開主機自己的頁面，由主機的登入畫面問 token。

const int defaultPort = 7443;
const int directPort = 7444;

enum HostMode { tailscale, direct }

class HostEntry {
  HostEntry({required this.name, required this.host, required this.port, required this.mode});

  final String name;
  final String host;
  final int port;
  final HostMode mode;

  bool get isDirect => mode == HostMode.direct;
  String get id => '${isDirect ? 'http' : 'https'}://$host:$port';

  Uri get viewerUri => Uri(scheme: isDirect ? 'http' : 'https', host: host, port: port, path: '/');

  Map<String, Object> toJson() => {'name': name, 'host': host, 'port': port, 'mode': mode.name};

  /// 只讀白名單欄位；其他欄位（例如 token）一律丟掉。驗證失敗回 null。
  static HostEntry? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final host = '${raw['host'] ?? ''}'.toLowerCase();
    final direct = raw['mode'] == 'direct';
    final port = raw['port'] is int ? raw['port'] as int : int.tryParse('${raw['port']}') ?? (direct ? directPort : defaultPort);
    final r = direct ? validateDirect(host, port) : validateHost(host, port);
    if (r.error != null) return null;
    return makeEntry(name: '${raw['name'] ?? ''}', parsed: r);
  }
}

class ParseResult {
  const ParseResult.error(String this.error) : host = '', port = 0, mode = HostMode.tailscale, warnings = const [];
  const ParseResult.ok(this.host, this.port, this.mode, this.warnings) : error = null;

  final String? error;
  final String host;
  final int port;
  final HostMode mode;
  final List<String> warnings;

  bool get ok => error == null;
}

HostEntry makeEntry({required String name, required ParseResult parsed}) {
  final label = name.trim().isEmpty ? parsed.host.split('.').first : name.trim();
  return HostEntry(
    name: label.length > 40 ? label.substring(0, 40) : label,
    host: parsed.host,
    port: parsed.port,
    mode: parsed.mode,
  );
}

/// 四段十進位 0–255，不接受前導 0。
List<int>? ipv4Octets(String text) {
  final parts = text.split('.');
  if (parts.length != 4) return null;
  final out = <int>[];
  for (final p in parts) {
    if (!RegExp(r'^\d{1,3}$').hasMatch(p) || (p.length > 1 && p[0] == '0')) return null;
    final v = int.parse(p);
    if (v > 255) return null;
    out.add(v);
  }
  return out;
}

bool isTailscaleIpv4(String host) {
  final o = ipv4Octets(host);
  return o != null && o[0] == 100 && o[1] >= 64 && o[1] <= 127;
}

/// 10/8、172.16/12、192.168/16、100.64/10。直連模式是明文 HTTP，只允許這些網段。
bool isPrivateIpv4(String host) {
  final o = ipv4Octets(host);
  if (o == null) return false;
  return o[0] == 10 || (o[0] == 172 && o[1] >= 16 && o[1] <= 31) || (o[0] == 192 && o[1] == 168) || isTailscaleIpv4(host);
}

final _label = RegExp(r'^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$');

/// 解析使用者輸入：完整網址、host:port 或只有主機名稱。
/// 沒寫協定時：IPv4 開頭當成直連（http），其他當成 Tailscale（https）。
ParseResult parseHostInput(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return const ParseResult.error('請輸入主機名稱');

  var candidate = text;
  if (!RegExp(r'^[a-zA-Z]+://').hasMatch(candidate)) {
    final hostPart = candidate.split(RegExp(r'[/:?#]')).first;
    candidate = (ipv4Octets(hostPart) != null ? 'http://' : 'https://') + candidate;
  }

  final Uri url;
  try {
    url = Uri.parse(candidate);
  } on FormatException {
    return const ParseResult.error('看不懂這個網址，請貼像 https://my-pc.example-tailnet.ts.net:7443 的格式');
  }
  if (url.userInfo.isNotEmpty) return const ParseResult.error('網址裡不能夾帶帳號密碼');
  if (url.query.toLowerCase().contains('token=')) {
    return const ParseResult.error('網址裡有 token。請把 ?token=… 刪掉再貼；token 等開啟時在主機的登入畫面輸入，App 不會存。');
  }
  if (RegExp(r'^/t/', caseSensitive: false).hasMatch(url.path)) {
    return const ParseResult.error('這是含 token 的登入連結（/T/…）。請只貼 http://IP:7444，token 不要存在 App 裡。');
  }

  final host = url.host.toLowerCase().replaceAll(RegExp(r'\.$'), '');
  if (url.scheme == 'http') return validateDirect(host, url.hasPort ? url.port : directPort);
  if (url.scheme != 'https') return const ParseResult.error('只支援 https://（Tailscale 模式）或 http://IP（直連模式）');
  return validateHost(host, url.hasPort ? url.port : defaultPort);
}

ParseResult validateDirect(String host, [int port = directPort]) {
  if (!isPrivateIpv4(host)) {
    return const ParseResult.error(
        'http:// 只能用在私有網段或 Tailscale 的 IP（10.x、172.16–31.x、192.168.x、100.64–127.x）。主機名稱請用 https://。');
  }
  if (port < 1 || port > 65535) return const ParseResult.error('連接埠要是 1 到 65535 的整數');
  final warnings = <String>['直連模式是純 HTTP，只在家裡的區網或 Tailscale 裡用；主機要先開「LAN / VPN 直連」，第一次開啟時在主機畫面輸入 token。'];
  if (!isTailscaleIpv4(host)) warnings.add('這是區網 IP，離開家裡的 Wi-Fi 就連不到；外出請用 100.x 的 Tailscale IP。');
  return ParseResult.ok(host, port, HostMode.direct, warnings);
}

/// Tailscale 模式：TLS 憑證只發給完整的 MagicDNS 名稱，所以 IP 和短名稱都要擋。
ParseResult validateHost(String host, [int port = defaultPort]) {
  if (host.isEmpty) return const ParseResult.error('請輸入主機名稱');
  if (ipv4Octets(host) != null || RegExp(r'^\d+(\.\d+){3}$').hasMatch(host) || host.contains(':') || host.startsWith('[')) {
    return const ParseResult.error(
        '不能用 IP 開 https。TailRemote 的 HTTPS 憑證只認完整主機名稱（例如 my-pc.example-tailnet.ts.net），用 IP 會出現憑證錯誤。要用 IP 請改走直連模式：http://100.x.x.x:7444。');
  }
  final labels = host.split('.');
  if (labels.any((l) => !_label.hasMatch(l))) return const ParseResult.error('主機名稱只能有英文小寫、數字和「-」，用「.」分段');
  if (labels.length == 1) {
    return ParseResult.error('「$host」是短名稱。請改用完整名稱，例如 $host.example-tailnet.ts.net（在 Tailscale App 的機器詳細資料裡可以複製）。');
  }
  final warnings = <String>[];
  if (!host.endsWith('.ts.net')) {
    warnings.add('這不是 *.ts.net 名稱。如果你用的是 Tailscale 模式，請改用 MagicDNS 完整名稱；自架網域請確認憑證有效。');
  } else if (labels.length < 4) {
    warnings.add('名稱看起來少了 tailnet 那一段，完整格式是 <機器>.<tailnet>.ts.net。');
  }
  if (port < 1 || port > 65535) return const ParseResult.error('連接埠要是 1 到 65535 的整數');
  if (port == directPort) warnings.add('7444 是 TailRemote 的直連模式（純 HTTP），https 應該用 7443。直連請輸入 http://100.x.x.x:7444。');
  return ParseResult.ok(host, port, HostMode.tailscale, warnings);
}
