// Platform-aware troubleshooting checklist for "連不上".
// 依照目前裝置給出「連不上」的檢查步驟。純函式，可測試。

export function detectPlatform(ua = '', { standalone = false } = {}) {
  const s = String(ua);
  const isIOS = /iPhone|iPad|iPod/i.test(s) || (/Macintosh/i.test(s) && /Mobile/i.test(s));
  const isAndroid = /Android/i.test(s);
  const isWindows = /Windows NT/i.test(s);
  const isMac = /Macintosh|Mac OS X/i.test(s) && !isIOS;
  const isEdge = /Edg\//i.test(s);
  const isChrome = /Chrome\/|CriOS\//i.test(s) && !isEdge && !/OPR\//i.test(s);
  const isFirefox = /Firefox\/|FxiOS\//i.test(s);
  const isSafari = /Safari\//i.test(s) && !isChrome && !isEdge && !isFirefox && !/Android/i.test(s);
  return {
    os: isIOS ? 'ios' : isAndroid ? 'android' : isWindows ? 'windows' : isMac ? 'mac' : 'other',
    browser: isEdge ? 'edge' : isChrome ? 'chrome' : isFirefox ? 'firefox' : isSafari ? 'safari' : 'other',
    mobile: isIOS || isAndroid,
    standalone,
  };
}

/**
 * Return ordered checklist items. Each: {id, title, detail}.
 * 順序＝最常見的原因放前面。
 */
export function checklist(platform) {
  const items = [];
  const { os, browser } = platform;

  items.push({
    id: 'tailscale-on',
    title: '這台裝置的 Tailscale 有開，而且是「Connected」',
    detail: os === 'ios' || os === 'android'
      ? '打開 Tailscale App，確認上方開關是開的、登入的是同一個 tailnet 帳號。手機的 VPN 一次只能開一個，其他 VPN（公司 VPN、廣告阻擋 App、Cloudflare WARP）要先關掉。'
      : '確認系統匣／選單列的 Tailscale 是 Connected，而且登入的帳號跟被控制的電腦同一個 tailnet。',
  });

  items.push({
    id: 'full-name',
    title: '用完整的 MagicDNS 名稱，不要用 IP 或短名稱',
    detail: 'TailRemote 的 HTTPS 憑證只發給 <機器>.<tailnet>.ts.net。用 100.x.x.x 或只打機器名稱，TLS 會被拒絕。這個 App 新增主機時已經會擋掉。',
  });

  if (os === 'android') {
    items.push({
      id: 'android-private-dns',
      title: 'Android「私人 DNS」要關掉（最常見）',
      detail: '設定 → 網路和網際網路（或「連線」）→ 私人 DNS → 選「關閉」。開著的時候手機會直接問外部 DNS，查不到 *.ts.net 的 tailnet 名稱。改完把 Tailscale 關掉再打開。',
    });
    items.push({
      id: 'tailscale-dns-setting',
      title: 'Tailscale App 裡的「Use Tailscale DNS」要開',
      detail: 'Tailscale App → 設定 → 確認「Use Tailscale DNS」是開的。',
    });
  }
  if (os === 'ios') {
    items.push({
      id: 'ios-dns',
      title: '關掉會搶 DNS 的設定',
      detail: '設定 → Apple 帳號 → iCloud → 私密轉送（iCloud Private Relay）先關掉；設定 → 一般 → VPN 與裝置管理 → DNS，若有裝其他 DNS 描述檔（例如廣告阻擋）先停用。Tailscale App 設定裡「Use Tailscale DNS」要開。',
    });
  }
  if (browser === 'chrome' || browser === 'edge') {
    items.push({
      id: 'secure-dns',
      title: `${browser === 'edge' ? 'Edge' : 'Chrome'} 的「安全 DNS」要關掉`,
      detail: browser === 'edge'
        ? 'edge://settings/privacy → 「使用安全 DNS」關掉。'
        : (os === 'android' || os === 'ios'
          ? 'Chrome → 設定 → 隱私權和安全性 → 使用安全 DNS → 關閉。'
          : '網址列輸入 chrome://settings/security → 「使用安全 DNS」關掉。這是電腦上最常見的原因。'),
    });
  }
  if (browser === 'firefox') {
    items.push({
      id: 'firefox-doh',
      title: 'Firefox 的「DNS over HTTPS」要關掉或設例外',
      detail: '設定 → 隱私權與安全性 → DNS over HTTPS → 關閉，或把 ts.net 加到例外。',
    });
  }

  items.push({
    id: 'host-online',
    title: '被控制的電腦醒著、TailRemote 有在跑',
    detail: '被控制的電腦睡著或 TailRemote 沒開就連不上。在另一台已經能連的裝置（例如 Windows 桌機）先開開看，能開代表主機沒問題、問題在這台裝置。',
  });

  items.push({
    id: 'acl',
    title: 'Tailscale ACL / grants 有放行這台裝置',
    detail: '網頁用 tcp:7443，影像用 P2P UDP。若 tailnet 有自訂 ACL，這台裝置到被控制電腦要允許 tcp:7443 和 udp:*。這要到 Tailscale 管理後台看，App 不會自動改。',
  });

  items.push({
    id: 'direct-fallback',
    title: '還是不行：改用直連模式（不靠 DNS）',
    detail: '在被控制的電腦上開「LAN / VPN 直連」（主機 App 裡切換，或主機上跑 tailremote direct on），然後在這個 App 新增 http://<主機的 100.x IP>:7444。直連不查 DNS，所以能繞過手機的 DNS 問題；token 在主機那邊看，開啟時輸入，不要存在 App 裡。',
  });

  items.push({
    id: 'retry',
    title: '改完任何設定，Tailscale 關掉再打開，再按「檢查」',
    detail: 'DNS 設定有快取，重新連線最快。',
  });
  return items;
}
