#!/usr/bin/env node
// RemoGate doctor：在「看畫面的那台電腦」上檢查為什麼連不到 TailRemote 主機。
// 只讀不寫：不改 DNS、不改 Tailscale、不改主機設定，只送 DNS 查詢和幾個 HTTPS GET。
//
// 用法：
//   node tools/doctor.mjs my-pc.example-tailnet.ts.net
//   node tools/doctor.mjs https://my-pc.example-tailnet.ts.net:7443 --redact   # 要貼給別人看時遮掉名稱和 IP
//   node tools/doctor.mjs --all            # 檢查 tailnet 裡每一台在線的機器（需要 tailscale CLI）
//
// 結束碼：0 全部通過；1 有項目失敗；2 參數錯誤。

import dns from 'node:dns';
import tls from 'node:tls';
import https from 'node:https';
import http from 'node:http';
import { execFile } from 'node:child_process';
import { parseHostInput, DEFAULT_PORT } from '../app/lib/hosts.js';

const MAGIC_DNS = '100.100.100.100';
const TIMEOUT = 6000;
const args = process.argv.slice(2);
const REDACT = args.includes('--redact');
const ALL = args.includes('--all');
const positional = args.filter((a) => !a.startsWith('--'));

const secrets = new Set();
function red(s) {
  let out = String(s);
  if (!REDACT) return out;
  for (const v of secrets) if (v) out = out.split(v).join('<redacted>');
  return out.replace(/\b100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3}\b/g, '100.x.x.x')
    .replace(/\b(192\.168|10)\.\d{1,3}\.\d{1,3}(\.\d{1,3})?\b/g, '<lan-ip>');
}
const say = (s = '') => console.log(red(s));
const OK = '✅', BAD = '❌', WARN = '⚠️ ', INFO = 'ℹ️ ';

function withTimeout(p, ms, label) {
  return Promise.race([p, new Promise((_, rej) => setTimeout(() => rej(new Error(`${label} 逾時（${ms / 1000} 秒）`)), ms))]);
}

function tailscaleStatus() {
  return new Promise((resolve) => {
    execFile('tailscale', ['status', '--json'], { timeout: TIMEOUT, windowsHide: true }, (err, stdout) => {
      if (err) return resolve(null);
      try { resolve(JSON.parse(stdout)); } catch { resolve(null); }
    });
  });
}

function httpsGet(host, port, path) {
  return new Promise((resolve, reject) => {
    const req = https.get({ host, port, path, servername: host, timeout: TIMEOUT, headers: { 'Cache-Control': 'no-store' } }, (res) => {
      const chunks = [];
      let size = 0;
      res.on('data', (c) => { size += c.length; if (size < 512 * 1024) chunks.push(c); });
      res.on('end', () => resolve({ status: res.statusCode, headers: res.headers, body: Buffer.concat(chunks).toString('utf8') }));
    });
    req.on('timeout', () => req.destroy(new Error('HTTPS 逾時')));
    req.on('error', reject);
  });
}

function tlsCheck(host, port, address) {
  return new Promise((resolve) => {
    const sock = tls.connect({ host: address, port, servername: host, timeout: TIMEOUT, rejectUnauthorized: false }, () => {
      const cert = sock.getPeerCertificate();
      const authorized = sock.authorized;
      const err = sock.authorizationError;
      sock.end();
      resolve({ authorized, error: err ? String(err) : null, subjectAltName: cert?.subjectaltname, validTo: cert?.valid_to, issuer: cert?.issuer?.O });
    });
    sock.on('timeout', () => { sock.destroy(); resolve({ authorized: false, error: 'TLS 逾時' }); });
    sock.on('error', (e) => resolve({ authorized: false, error: e.code || e.message }));
  });
}

async function checkHost(host, port, ts) {
  secrets.add(host);
  secrets.add(host.split('.').slice(1).join('.'));
  let failed = false;
  const fail = (s) => { failed = true; say(`  ${BAD} ${s}`); };

  say(`\n== ${host}:${port} ==`);

  // 1. tailnet 裡有沒有這台、在不在線、直連還是走 DERP
  if (ts) {
    const peer = Object.values(ts.Peer || {}).find((p) => (p.DNSName || '').replace(/\.$/, '') === host);
    const self = (ts.Self?.DNSName || '').replace(/\.$/, '') === host;
    if (self) say(`  ${INFO} 這就是本機（自己連自己，TailRemote 會顯示 sameDevice）`);
    else if (!peer) say(`  ${WARN} tailnet 清單裡找不到這個名稱：確認是同一個 tailnet，或名稱有沒有打錯`);
    else {
      (peer.TailscaleIPs || []).forEach((ip) => secrets.add(ip));
      if (!peer.Online) fail('Tailscale 顯示這台主機「離線」：主機可能睡著或 Tailscale 沒開');
      else if (peer.CurAddr) say(`  ${OK} Tailscale 在線，直連 P2P`);
      else if (peer.Relay) say(`  ${WARN} Tailscale 在線，但目前走 DERP 中繼（${peer.Relay}），畫面可能會卡。還沒傳過資料時也會先顯示中繼`);
      else say(`  ${OK} Tailscale 在線`);
    }
  }

  // 2. DNS：系統解析器 vs. MagicDNS 直接問
  let sysAddr = null, magicAddr = null;
  try {
    sysAddr = (await withTimeout(dns.promises.lookup(host, { family: 4 }), TIMEOUT, 'DNS')).address;
    say(`  ${OK} 系統 DNS 查得到：${sysAddr}`);
  } catch (e) {
    fail(`系統 DNS 查不到（${e.code || e.message}）`);
  }
  try {
    const r = new dns.promises.Resolver({ timeout: 3000, tries: 1 });
    r.setServers([MAGIC_DNS]);
    magicAddr = (await withTimeout(r.resolve4(host), TIMEOUT, 'MagicDNS'))[0];
    say(`  ${OK} MagicDNS（${MAGIC_DNS}）查得到：${magicAddr}`);
  } catch (e) {
    say(`  ${WARN} 直接問 MagicDNS 失敗（${e.code || e.message}）：這台的 Tailscale 可能沒開，或沒有啟用 MagicDNS`);
  }
  if (!sysAddr && magicAddr) {
    say(`  ${INFO} 判斷：MagicDNS 本身正常，是這台電腦的 DNS 設定沒有交給 Tailscale。`);
    say(`       檢查 Tailscale 的「Use Tailscale DNS」、VPN/防毒的 DNS 攔截。注意：瀏覽器的「安全 DNS（DoH）」這裡測不到，要另外關。`);
  }
  if (sysAddr && magicAddr && sysAddr !== magicAddr) say(`  ${WARN} 系統 DNS 和 MagicDNS 回的位址不一樣，可能有別的 DNS 在搶答`);
  const addr = sysAddr || magicAddr;
  if (!addr) return false;

  // 3. TLS：憑證要對得上完整名稱
  const t = await tlsCheck(host, port, addr);
  if (t.authorized) say(`  ${OK} TLS 憑證有效（${t.issuer || '未知簽發者'}，到期 ${t.validTo}）`);
  else fail(`TLS 失敗：${t.error}${t.subjectAltName ? `（憑證名稱：${t.subjectAltName}）` : ''}`);

  // 4. HTTPS：主機有沒有在服務
  try {
    const icon = await httpsGet(host, port, `/icon.svg?probe=${Date.now()}`);
    if (icon.status === 200) say(`  ${OK} TailRemote 網頁有回應（GET /icon.svg 200）`);
    else if (icon.status === 403) fail('主機回 403：連線不是從 tailnet 進來，或被 TailRemote 的同源檢查擋掉');
    else fail(`GET /icon.svg 回 ${icon.status}`);
    if (icon.headers['x-frame-options']) say(`  ${INFO} 主機設定 X-Frame-Options: ${icon.headers['x-frame-options']}（不能內嵌，只能開新視窗）`);
  } catch (e) {
    fail(`HTTPS 連不上：${e.code || e.message}。主機的 TailRemote 可能沒開，或 Tailscale Serve 沒啟用 7443`);
    return !failed;
  }

  // 5. /api/status：只挑不敏感的欄位印
  try {
    const st = await httpsGet(host, port, '/api/status');
    if (st.status === 200) {
      const d = JSON.parse(st.body);
      const u = d.update || {};
      say(`  ${OK} 主機狀態：TailRemote ${u.current || '?'}，平台 ${d.platform || '?'}，連線中 ${d.connections ?? '?'} 個，編碼 ${(d.codecs || []).join('/') || '?'}`);
      if (u.state === 'available' && u.available) say(`  ${INFO} 主機有新版 ${u.available} 可更新（在主機上按更新，這個工具不會動它）`);
      if (d.screenRecording === false) fail('主機沒有「螢幕錄製」權限，連上也會黑畫面');
      if (d.accessibility === false) say(`  ${WARN} 主機沒有「輔助使用」權限，看得到畫面但不能操作`);
      if (d.direct) say(`  ${INFO} LAN / VPN 直連模式（7444）：${d.direct.enabled ? '已開啟' : '關閉'}`);
      if (d.displayError) say(`  ${WARN} 主機顯示器錯誤：${d.displayError}`);
      if (d.networkError) say(`  ${WARN} 主機網路錯誤：${d.networkError}`);
    } else {
      say(`  ${WARN} GET /api/status 回 ${st.status}`);
    }
  } catch (e) {
    say(`  ${WARN} 讀不到 /api/status：${e.message}`);
  }
  return !failed;
}

/** 直連模式：http://IP:7444。只看主機有沒有在聽、有沒有要求 token；不送 token。 */
function checkDirect(host, port) {
  secrets.add(host);
  say(`\n== http://${host}:${port}（直連模式）==`);
  return new Promise((resolve) => {
    const req = http.get({ host, port, path: '/api/status', timeout: TIMEOUT }, (res) => {
      res.resume();
      if (res.statusCode === 401) say(`  ${OK} 主機的直連模式有開，需要 token（正常）。開啟網頁時在主機畫面輸入 token`);
      else if (res.statusCode === 403) say(`  ${BAD} 主機回 403：直連模式可能沒開（主機上 tailremote direct on）`);
      else say(`  ${INFO} 主機回 HTTP ${res.statusCode}`);
      resolve(res.statusCode === 401 || res.statusCode === 200);
    });
    req.on('timeout', () => req.destroy(new Error('逾時')));
    req.on('error', (e) => {
      say(`  ${BAD} 連不上 ${port} 埠（${e.code || e.message}）：主機的直連模式沒開、防火牆擋住，或這個 IP 不對`);
      resolve(false);
    });
  });
}

async function main() {
  const ts = await tailscaleStatus();
  if (!ts) say(`${WARN} 找不到 tailscale 指令或讀不到狀態，略過 tailnet 檢查`);
  else {
    const selfOnline = ts.BackendState === 'Running';
    say(`${selfOnline ? OK : BAD} 本機 Tailscale：${ts.BackendState}${ts.CurrentTailnet?.MagicDNSEnabled === false ? '（MagicDNS 沒開！）' : ''}`);
  }

  let targets = [];
  if (ALL) {
    if (!ts) { console.error('--all 需要 tailscale CLI'); process.exit(2); }
    targets = Object.values(ts.Peer || {}).filter((p) => p.Online && p.DNSName)
      .map((p) => ({ host: p.DNSName.replace(/\.$/, ''), port: DEFAULT_PORT }));
    if (!targets.length) say(`${WARN} tailnet 裡沒有其他在線的機器`);
  } else {
    if (!positional.length) {
      console.error('用法：node tools/doctor.mjs <主機完整名稱或網址> [--redact]\n      node tools/doctor.mjs --all');
      process.exit(2);
    }
    for (const raw of positional) {
      const p = parseHostInput(raw);
      if (p.error) { console.error(`${BAD} ${raw}：${p.error}`); process.exit(2); }
      p.warnings.forEach((w) => say(`${WARN} ${w}`));
      targets.push({ host: p.host, port: p.port, mode: p.mode });
    }
  }

  let allOk = true;
  for (const t of targets) {
    const ok = t.mode === 'direct' ? await checkDirect(t.host, t.port) : await checkHost(t.host, t.port, ts);
    allOk = ok && allOk;
  }
  say(`\n${allOk ? OK + ' 全部通過' : BAD + ' 有項目失敗，照上面的提示檢查'}`);
  say(`${INFO} 瀏覽器另外要確認：Chrome/Edge 的「安全 DNS」要關，不然網頁還是打不開。`);
  process.exit(allOk ? 0 : 1);
}

main();
