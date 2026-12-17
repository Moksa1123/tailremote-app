import {
  STORAGE_KEY, parseHostInput, makeEntry, addEntry, removeEntry,
  viewerUrl, probeUrl, canProbeFrom, sanitizeImported, exportList,
} from './lib/hosts.js';
import { detectPlatform, checklist } from './lib/diagnose.js';

const VERSION = '0.1.0';
const PROBE_TIMEOUT_MS = 6000;
const $ = (id) => document.getElementById(id);

// ---------- storage ----------
function load() {
  try {
    const raw = localStorage.getItem(STORAGE_KEY);
    const r = sanitizeImported(raw ? JSON.parse(raw) : []);
    return r.list || [];
  } catch {
    return [];
  }
}
function save(list) {
  localStorage.setItem(STORAGE_KEY, JSON.stringify(list));
}

let hosts = load();
const status = new Map(); // id -> {state, text}

// ---------- probe ----------
/**
 * 用 <img> 載入主機的 icon.svg 來判斷連不連得到。
 * 瀏覽器不讓我們讀跨來源的 API 回應（主機沒開 CORS），但圖片可以跨來源載入：
 * 載得到 = DNS、TLS、Tailscale 路由都通。載不到時瀏覽器不告訴我們原因，所以搭配檢查清單。
 */
function probe(entry) {
  return new Promise((resolve) => {
    const img = new Image();
    const started = performance.now();
    const timer = setTimeout(() => {
      img.src = '';
      resolve({ ok: false, reason: 'timeout' });
    }, PROBE_TIMEOUT_MS);
    img.onload = () => {
      clearTimeout(timer);
      resolve({ ok: true, ms: Math.round(performance.now() - started) });
    };
    img.onerror = () => {
      clearTimeout(timer);
      resolve({ ok: false, reason: 'error', ms: Math.round(performance.now() - started) });
    };
    img.referrerPolicy = 'no-referrer';
    img.src = probeUrl(entry);
  });
}

async function check(entry) {
  if (!canProbeFrom(entry, location.protocol)) {
    setStatus(entry.id, 'unknown', '直連模式（http）在這個網頁版沒辦法自動檢查，直接按「開啟」試試。');
    return;
  }
  setStatus(entry.id, 'checking', '檢查中…');
  if (!navigator.onLine) {
    setStatus(entry.id, 'bad', '這台裝置沒有網路');
    return;
  }
  const r = await probe(entry);
  if (r.ok) {
    setStatus(entry.id, 'ok', `連得到（${r.ms} ms）`);
  } else if (r.reason === 'timeout') {
    setStatus(entry.id, 'bad', '逾時：可能 Tailscale 沒開、主機睡著，或 DNS 查不到。點「連不上？」看檢查步驟。');
  } else {
    setStatus(entry.id, 'bad', '連不上：最常見是 DNS（安全 DNS／私人 DNS）或憑證問題。點「連不上？」看檢查步驟。');
  }
}

function setStatus(id, state, text) {
  status.set(id, { state, text });
  const card = document.querySelector(`[data-id="${CSS.escape(id)}"]`);
  if (!card) return;
  card.querySelector('.dot').dataset.state = state;
  card.querySelector('.hstatus').textContent = text;
}

// ---------- render ----------
function render() {
  const listEl = $('hostList');
  listEl.replaceChildren();
  const tpl = $('hostTpl');
  for (const entry of hosts) {
    const node = tpl.content.firstElementChild.cloneNode(true);
    node.dataset.id = entry.id;
    node.querySelector('.hname').textContent = entry.name;
    node.querySelector('.haddr').textContent = viewerUrl(entry);
    node.querySelector('.hmode').textContent = entry.mode === 'direct' ? '直連（http + token）' : 'Tailscale（https）';
    const st = status.get(entry.id);
    if (st) {
      node.querySelector('.dot').dataset.state = st.state;
      node.querySelector('.hstatus').textContent = st.text;
    }
    node.querySelector('.act-open').onclick = () => openViewer(entry);
    node.querySelector('.act-check').onclick = () => check(entry);
    node.querySelector('.act-qr').onclick = () => showQr(entry);
    node.querySelector('.act-del').onclick = () => {
      if (!confirm(`要從清單刪除「${entry.name}」嗎？（不會動到那台電腦）`)) return;
      hosts = removeEntry(hosts, entry.id);
      status.delete(entry.id);
      save(hosts);
      render();
    };
    listEl.append(node);
  }
  $('emptyHint').hidden = hosts.length > 0;
}

function openViewer(entry) {
  // TailRemote 主機回 X-Frame-Options: DENY，不能內嵌，只能開新分頁／視窗。
  const w = window.open(viewerUrl(entry), '_blank', 'noopener,noreferrer');
  if (!w) location.href = viewerUrl(entry);
}

function qrSvg(text) {
  const qr = window.qrcode(0, 'M');
  qr.addData(text);
  qr.make();
  return qr.createSvgTag({ cellSize: 8, margin: 2, scalable: true });
}

/** 列印用的卡片：每台主機一張，含 QR、網址和三個步驟。 */
function printCards(list) {
  const area = $('printArea');
  area.replaceChildren();
  for (const entry of list) {
    const card = document.createElement('section');
    card.className = 'print-card';
    const h = document.createElement('h2');
    h.textContent = entry.name;
    const box = document.createElement('div');
    box.className = 'qrbox';
    box.innerHTML = qrSvg(viewerUrl(entry));
    const u = document.createElement('p');
    u.className = 'qrurl';
    u.textContent = viewerUrl(entry);
    const steps = document.createElement('ol');
    for (const t of ['手機打開 Tailscale（Connected）', '相機掃 QR code', entry.mode === 'direct' ? '在主機畫面輸入 token' : '連不上就看 RemoGate「連不上？」']) {
      const li = document.createElement('li');
      li.textContent = t;
      steps.append(li);
    }
    card.append(h, box, u, steps);
    area.append(card);
  }
  window.print();
}

function showQr(entry) {
  const url = viewerUrl(entry);
  $('qrBox').innerHTML = qrSvg(url);
  $('qrPrint').onclick = () => { $('qrDialog').close(); printCards([entry]); };
  $('qrTitle').textContent = `掃碼操作「${entry.name}」`;
  $('qrUrl').textContent = url;
  $('qrDialog').showModal();
}

// ---------- events ----------
$('addForm').addEventListener('submit', (ev) => {
  ev.preventDefault();
  const msg = $('addMsg');
  msg.className = 'msg';
  const parsed = parseHostInput($('addHost').value);
  if (parsed.error) {
    msg.textContent = parsed.error;
    msg.classList.add('err');
    return;
  }
  const entry = makeEntry({ name: $('addName').value, host: parsed.host, port: parsed.port, mode: parsed.mode });
  const r = addEntry(hosts, entry);
  if (r.error) {
    msg.textContent = r.error;
    msg.classList.add('err');
    return;
  }
  hosts = r.list;
  save(hosts);
  msg.textContent = parsed.warnings.length ? parsed.warnings.join(' ') : '已加入，正在檢查…';
  if (parsed.warnings.length) msg.classList.add('warn');
  $('addHost').value = '';
  $('addName').value = '';
  render();
  check(entry);
});

$('checkAll').onclick = () => hosts.forEach(check);

$('exportBtn').onclick = () => {
  const blob = new Blob([exportList(hosts)], { type: 'application/json' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'remogate-hosts.json';
  a.click();
  setTimeout(() => URL.revokeObjectURL(a.href), 1000);
};

$('importFile').onchange = async (ev) => {
  const file = ev.target.files?.[0];
  ev.target.value = '';
  if (!file || file.size > 64 * 1024) return alert('檔案太大或沒有選檔案');
  try {
    const r = sanitizeImported(JSON.parse(await file.text()));
    if (r.error) return alert(r.error);
    let added = 0;
    for (const e of r.list) {
      const res = addEntry(hosts, e);
      if (!res.error) { hosts = res.list; added++; }
    }
    save(hosts);
    render();
    alert(`匯入 ${added} 台。${r.errors.length ? '\n略過：\n' + r.errors.join('\n') : ''}`);
  } catch {
    alert('檔案不是有效的 JSON');
  }
};

$('qrClose').onclick = () => $('qrDialog').close();
$('printCards').onclick = () => {
  if (!hosts.length) return alert('清單是空的，先到「我的電腦」新增主機');
  printCards(hosts);
};

document.querySelectorAll('.tab').forEach((btn) => {
  btn.onclick = () => {
    document.querySelectorAll('.tab').forEach((b) => b.classList.toggle('active', b === btn));
    document.querySelectorAll('.view').forEach((v) => { v.hidden = v.id !== `view-${btn.dataset.view}`; });
  };
});

// ---------- help ----------
const platform = detectPlatform(navigator.userAgent, {
  standalone: matchMedia('(display-mode: standalone)').matches,
});
const osName = { ios: 'iPhone / iPad', android: 'Android', windows: 'Windows', mac: 'Mac', other: '其他' }[platform.os];
const brName = { chrome: 'Chrome', edge: 'Edge', safari: 'Safari', firefox: 'Firefox', other: '其他瀏覽器' }[platform.browser];
$('platformLabel').textContent = `${osName}・${brName}`;
for (const item of checklist(platform)) {
  const li = document.createElement('li');
  const b = document.createElement('b');
  b.textContent = item.title;
  const p = document.createElement('p');
  p.textContent = item.detail;
  li.append(b, p);
  $('checklist').append(li);
}
$('appVersion').textContent = VERSION;

render();
hosts.forEach(check);

if ('serviceWorker' in navigator && location.protocol !== 'file:') {
  navigator.serviceWorker.register('sw.js').catch(() => {});
}
