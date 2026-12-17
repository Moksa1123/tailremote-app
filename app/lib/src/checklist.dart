// SPDX-License-Identifier: AGPL-3.0-only
// 「連不上？」檢查清單，依平台排序（最常見的原因放前面）。

class CheckItem {
  const CheckItem(this.id, this.title, this.detail);
  final String id;
  final String title;
  final String detail;
}

List<CheckItem> checklistFor(String os) {
  final mobile = os == 'android' || os == 'ios';
  return [
    CheckItem(
      'tailscale-on',
      '這台裝置的 Tailscale 有開，而且是 Connected',
      mobile
          ? '打開 Tailscale App，確認開關是開的、登入同一個 tailnet。手機一次只能開一個 VPN，公司 VPN、廣告阻擋、Cloudflare WARP 要先關。'
          : '選單列的 Tailscale 圖示要是 Connected，帳號跟被控制的電腦同一個 tailnet。',
    ),
    const CheckItem('full-name', '用完整的 MagicDNS 名稱，不要用 IP 或短名稱',
        'TailRemote 的 HTTPS 憑證只發給 <機器>.<tailnet>.ts.net。新增主機時 App 已經會擋 IP 和短名稱。'),
    if (os == 'android') ...const [
      CheckItem('android-private-dns', 'Android「私人 DNS」要關掉（最常見）',
          '設定 → 網路和網際網路（或「連線」→ 更多連線設定）→ 私人 DNS → 選「關閉」。設成指定供應商時，手機會直接問外部 DNS，查不到 tailnet 的名稱。改完把 Tailscale 關掉再打開。'),
      CheckItem('tailscale-dns', 'Tailscale App 裡「Use Tailscale DNS」要開', 'Tailscale App → 設定 → Use Tailscale DNS。'),
    ],
    if (os == 'ios') const CheckItem('ios-dns', '關掉會搶 DNS 的設定', 'iCloud 私密轉送、DNS 描述檔（廣告阻擋）先停用；Tailscale 的「Use Tailscale DNS」要開。'),
    if (os == 'macos') const CheckItem('macos-dns', '關掉會搶 DNS 的軟體', '其他 VPN、NextDNS、AdGuard、iCloud 私密轉送都可能把 MagicDNS 繞過。系統設定 → 網路 → 看有沒有別的 VPN／DNS 設定。'),
    const CheckItem('app-diagnose', '在 App 裡按「診斷」看是哪一步失敗',
        '「系統 DNS 查不到、MagicDNS 查得到」＝這台裝置的 DNS 設定問題；「連不上 7443」＝主機沒開或睡著；「TLS 失敗」＝名稱或憑證問題。'),
    const CheckItem('host-online', '被控制的電腦醒著、TailRemote 有在跑',
        '在另一台已經能連的裝置先試，能開代表主機沒問題、問題在這台裝置。'),
    const CheckItem('acl', 'Tailscale ACL／grants 有放行',
        '網頁用 tcp:7443，影像用 P2P UDP。tailnet 有自訂 ACL 時，這台裝置到主機要允許 tcp:7443 和 udp:*。'),
    const CheckItem('direct-fallback', '還是不行：改用直連模式（不靠 DNS）',
        '在被控制的電腦開「LAN / VPN 直連」，然後在 App 新增 http://<主機的 100.x IP>:7444。token 在主機上看，開啟時在主機的登入畫面輸入，App 不會存。'),
    const CheckItem('retry', '改完設定，Tailscale 關掉再打開，再按一次「診斷」', 'DNS 有快取，重新連線最快。'),
  ];
}
