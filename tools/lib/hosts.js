// Host list model + validation. Pure functions, no DOM, so they run in Node tests too.
// 主機清單的資料模型與驗證。不碰 DOM，方便用 node --test 測試。
//
// 兩種模式（對應 TailRemote 主機的兩種服務方式）：
// - tailscale：https://<機器>.<tailnet>.ts.net:7443，Tailscale Serve 提供憑證，靠 tailnet 身分認證，不用 token。
// - direct：   http://<私有或 Tailscale IPv4>:7444，主機的「LAN / VPN 直連」模式，純 HTTP + token。
//              App 不經手 token：只開主機自己的網頁，由主機的登入畫面問 token。

export const DEFAULT_PORT = 7443;
export const DIRECT_PORT = 7444;
export const STORAGE_KEY = 'remogate.hosts.v1';

const IPV4 = /^\d{1,3}(\.\d{1,3}){3}$/;
const LABEL = /^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$/;

/** 四段十進位 0–255，不接受前導 0。 */
export function ipv4Octets(text) {
  const parts = String(text).split('.');
  if (parts.length !== 4) return null;
  const out = [];
  for (const p of parts) {
    if (!/^\d{1,3}$/.test(p) || (p.length > 1 && p[0] === '0')) return null;
    const v = Number(p);
    if (v > 255) return null;
    out.push(v);
  }
  return out;
}

export function isTailscaleIpv4(host) {
  const o = ipv4Octets(host);
  return Boolean(o && o[0] === 100 && o[1] >= 64 && o[1] <= 127);
}

/** 10/8、172.16/12、192.168/16、100.64/10。Direct 模式是明文 HTTP，只允許這些網段。 */
export function isPrivateIpv4(host) {
  const o = ipv4Octets(host);
  if (!o) return false;
  return o[0] === 10 || (o[0] === 172 && o[1] >= 16 && o[1] <= 31) || (o[0] === 192 && o[1] === 168) || isTailscaleIpv4(host);
}

/**
 * Parse whatever the user typed (full URL, host:port, bare host).
 * 解析使用者輸入：可以貼完整網址、host:port 或只有主機名稱。
 * 沒寫協定時：IPv4 開頭當成 direct（http），其他當成 tailscale（https）。
 */
export function parseHostInput(raw) {
  const text = String(raw ?? '').trim();
  if (!text) return { error: '請輸入主機名稱' };

  let candidate = text;
  if (!/^[a-z]+:\/\//i.test(candidate)) {
    const hostPart = candidate.split(/[/:?#]/)[0];
    candidate = (ipv4Octets(hostPart) ? 'http://' : 'https://') + candidate;
  }

  let url;
  try {
    url = new URL(candidate);
  } catch {
    return { error: '看不懂這個網址，請貼像 https://my-pc.example-tailnet.ts.net:7443 的格式' };
  }
  if (url.username || url.password) return { error: '網址裡不能夾帶帳號密碼' };
  if (url.search && /token=/i.test(url.search)) {
    return { error: '網址裡有 token。請把 ?token=… 刪掉再貼；token 等開啟時在主機的登入畫面輸入，App 不會存。' };
  }
  if (/^\/t\//i.test(url.pathname)) {
    return { error: '這是含 token 的登入連結（/T/…）。請只貼 http://IP:7444，token 不要存在 App 裡。' };
  }

  const host = url.hostname.toLowerCase().replace(/\.$/, '');
  if (url.protocol === 'http:') {
    return validateDirect(host, url.port ? Number(url.port) : DIRECT_PORT);
  }
  if (url.protocol !== 'https:') return { error: '只支援 https://（Tailscale 模式）或 http://IP（直連模式）' };
  return validateHost(host, url.port ? Number(url.port) : DEFAULT_PORT);
}

/** Direct 模式（http://IP:7444）。 */
export function validateDirect(host, port = DIRECT_PORT) {
  if (!isPrivateIpv4(host)) {
    return {
      error: 'http:// 只能用在私有網段或 Tailscale 的 IP（10.x、172.16–31.x、192.168.x、100.64–127.x）。主機名稱請用 https://。',
    };
  }
  if (!Number.isInteger(port) || port < 1 || port > 65535) return { error: '連接埠要是 1 到 65535 的整數' };
  const warnings = ['直連模式是純 HTTP，只在家裡的區網或 Tailscale 裡用；主機要先開「LAN / VPN 直連」，第一次開啟時在主機畫面輸入 token。'];
  if (!isTailscaleIpv4(host)) warnings.push('這是區網 IP，離開家裡的 Wi-Fi 就連不到；外出請用 100.x 的 Tailscale IP。');
  return { host, port, mode: 'direct', warnings };
}

/**
 * Validate a hostname for TailRemote's Tailscale mode.
 * TLS 憑證只發給完整的 MagicDNS 名稱（xxx.<tailnet>.ts.net），所以 IP 和短名稱都要擋。
 */
export function validateHost(host, port = DEFAULT_PORT) {
  const warnings = [];
  if (!host) return { error: '請輸入主機名稱' };

  if (IPV4.test(host) || host.includes(':') || host.startsWith('[')) {
    return {
      error: '不能用 IP 開 https。TailRemote 的 HTTPS 憑證只認完整主機名稱（例如 my-pc.example-tailnet.ts.net），用 IP 會出現憑證錯誤。要用 IP 請改走直連模式：http://100.x.x.x:7444。',
    };
  }

  const labels = host.split('.');
  if (labels.some((l) => !LABEL.test(l))) {
    return { error: '主機名稱只能有英文小寫、數字和「-」，用「.」分段' };
  }

  if (labels.length === 1) {
    return {
      error: `「${host}」是短名稱。請改用完整名稱，例如 ${host}.example-tailnet.ts.net（在 Tailscale App 的機器詳細資料裡可以複製）。`,
    };
  }

  if (!host.endsWith('.ts.net')) {
    warnings.push('這不是 *.ts.net 名稱。如果你用的是 Tailscale 模式，請改用 MagicDNS 完整名稱；自架網域請確認憑證有效。');
  } else if (labels.length < 4) {
    warnings.push('名稱看起來少了 tailnet 那一段，完整格式是 <機器>.<tailnet>.ts.net。');
  }

  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    return { error: '連接埠要是 1 到 65535 的整數' };
  }
  if (port === DIRECT_PORT) {
    warnings.push('7444 是 TailRemote 的直連模式（純 HTTP），https 應該用 7443。直連請輸入 http://100.x.x.x:7444。');
  }

  return { host, port, mode: 'tailscale', warnings };
}

export function viewerUrl(entry) {
  const direct = entry.mode === 'direct';
  const scheme = direct ? 'http' : 'https';
  const defaultPort = direct ? 80 : 443;
  const port = entry.port && entry.port !== defaultPort ? `:${entry.port}` : '';
  return `${scheme}://${entry.host}${port}/`;
}

/** URL used to probe reachability. icon.svg is a plain GET that the host serves to tailnet peers. */
export function probeUrl(entry, nonce = Date.now()) {
  return `${viewerUrl(entry)}icon.svg?probe=${encodeURIComponent(String(nonce))}`;
}

/** 從 https 頁面不能載入 http 資源（混合內容），所以直連主機在網頁版沒辦法自動檢查。 */
export function canProbeFrom(entry, pageProtocol) {
  return entry.mode !== 'direct' || pageProtocol === 'http:';
}

export function makeEntry({ name, host, port, mode = 'tailscale' }) {
  const p = port ?? (mode === 'direct' ? DIRECT_PORT : DEFAULT_PORT);
  const label = String(name ?? '').trim() || host.split('.')[0];
  return {
    id: `${mode === 'direct' ? 'http' : 'https'}://${host}:${p}`,
    name: label.slice(0, 40),
    host,
    port: p,
    mode,
    addedAt: new Date().toISOString(),
  };
}

export function addEntry(list, entry) {
  if (list.some((e) => e.id === entry.id)) return { list, error: '這台主機已經在清單裡了' };
  return { list: [...list, entry] };
}

export function removeEntry(list, id) {
  return list.filter((e) => e.id !== id);
}

/** Only keep the fields we know; never import unknown keys (tokens etc.). 匯入時只留白名單欄位。 */
export function sanitizeImported(data) {
  const arr = Array.isArray(data) ? data : Array.isArray(data?.hosts) ? data.hosts : null;
  if (!arr) return { error: '檔案格式不對，應該是主機清單 JSON' };
  const out = [];
  const errors = [];
  for (const item of arr) {
    const host = String(item?.host ?? '').toLowerCase();
    const direct = item?.mode === 'direct';
    const port = Number(item?.port ?? (direct ? DIRECT_PORT : DEFAULT_PORT));
    const r = direct ? validateDirect(host, port) : validateHost(host, port);
    if (r.error) {
      errors.push(`${item?.host ?? '(空白)'}：${r.error}`);
      continue;
    }
    const entry = makeEntry({ name: item?.name, host: r.host, port: r.port, mode: r.mode });
    if (!out.some((e) => e.id === entry.id)) out.push(entry);
  }
  return { list: out, errors };
}

export function exportList(list) {
  return JSON.stringify(
    { format: 'remogate-hosts', version: 1, hosts: list.map(({ name, host, port, mode }) => ({ name, host, port, mode })) },
    null,
    2,
  );
}
