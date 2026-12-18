#!/usr/bin/env node
// commit / push 前的檢查：找 token、金鑰、真的 tailnet 名稱、Tailscale IP、email。
// 掃描範圍：git 追蹤中的檔案 + 還沒追蹤但沒被 .gitignore 排除的檔案。
// 用法：node tools/check-secrets.mjs      結束碼 0＝乾淨，1＝有可疑內容
import { execFileSync } from 'node:child_process';
import { readFileSync } from 'node:fs';

// 文件和測試裡刻意使用的範例值
const ALLOWED_TAILNETS = new Set(['example-tailnet', 'tailnet', 'example']);
const ALLOWED_IPS = new Set([
  '100.100.100.100', // MagicDNS 固定位址
  '100.64.0.9', '100.64.1.2', '100.127.0.1', '100.128.0.1', '100.64.0.0',
]);
const ALLOWED_EMAILS = /^(noreply@anthropic\.com|hello@lewiso\.com|[^@]+@([a-z0-9-]+\.)*(example\.(com|org)|example-tailnet\.ts\.net))$/i;

const RULES = [
  { name: 'Tailscale auth key', re: /tskey-[a-z]+-[A-Za-z0-9-]{10,}/g },
  { name: 'GitHub token', re: /\b(gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,})\b/g },
  { name: 'API key', re: /\b(sk-[A-Za-z0-9_-]{20,}|AKIA[0-9A-Z]{16}|AIza[0-9A-Za-z_-]{35})\b/g },
  { name: '私鑰', re: /-----BEGIN [A-Z ]*PRIVATE KEY-----/g },
  { name: 'URL 裡的 token', re: /[?&]token=[A-Za-z0-9_\-.~%]{8,}/g },
  { name: '直連登入連結', re: /:7444\/[Tt]\/[A-Za-z0-9_\-.~%]{8,}/g },
  {
    name: 'tailnet 主機名稱',
    re: /\b[a-z0-9-]+\.([a-z0-9-]+)\.ts\.net\b/gi,
    allow: (m) => ALLOWED_TAILNETS.has(m[1].toLowerCase()),
  },
  {
    name: 'Tailscale IP',
    re: /\b100\.(6[4-9]|[7-9]\d|1[01]\d|12[0-7])\.\d{1,3}\.\d{1,3}\b/g,
    allow: (m) => ALLOWED_IPS.has(m[0]),
  },
  {
    name: 'email',
    re: /\b[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}\b/g,
    // 「名稱@2x.png」是 Apple 的圖檔解析度寫法，不是 email。
    allow: (m) => ALLOWED_EMAILS.test(m[0]) || /@\d+(\.\d+)?x\.(png|jpe?g|pdf)$/i.test(m[0]),
  },
];

const SKIP = [/^LICENSE$/, /^package-lock\.json$/, /^app\/pubspec\.lock$/];

function files() {
  const out = execFileSync('git', ['ls-files', '-z', '--cached', '--others', '--exclude-standard'], { encoding: 'utf8' });
  return [...new Set(out.split('\0').filter(Boolean))].filter((f) => !SKIP.some((re) => re.test(f)));
}

let hits = 0;
for (const file of files()) {
  let text;
  try {
    text = readFileSync(file, 'utf8');
  } catch {
    continue;
  }
  const lines = text.split(/\r?\n/);
  lines.forEach((line, i) => {
    for (const rule of RULES) {
      rule.re.lastIndex = 0;
      for (const m of line.matchAll(rule.re)) {
        if (rule.allow?.(m)) continue;
        hits++;
        const shown = m[0].length > 12 ? m[0].slice(0, 6) + '…' : m[0];
        console.log(`❌ ${file}:${i + 1}  ${rule.name}：${shown}`);
      }
    }
  });
}

if (hits) {
  console.log(`\n找到 ${hits} 個可疑內容。改成 example 值再 commit。`);
  process.exit(1);
}
console.log('✅ 沒有找到 token、金鑰、真實 tailnet 名稱、Tailscale IP 或私人 email。');
