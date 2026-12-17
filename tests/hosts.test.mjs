import { test } from 'node:test';
import assert from 'node:assert/strict';
import {
  parseHostInput, validateHost, viewerUrl, probeUrl, makeEntry, addEntry, removeEntry,
  sanitizeImported, exportList, isPrivateIpv4, isTailscaleIpv4, canProbeFrom,
} from '../app/lib/hosts.js';
import { detectPlatform, checklist } from '../app/lib/diagnose.js';

const FQDN = 'my-pc.example-tailnet.ts.net';

test('完整網址、host:port、裸名稱都能解析', () => {
  for (const input of [`https://${FQDN}:7443/`, `${FQDN}:7443`, FQDN, `  ${FQDN.toUpperCase()}  `]) {
    const r = parseHostInput(input);
    assert.equal(r.error, undefined, input);
    assert.equal(r.host, FQDN);
    assert.equal(r.port, 7443);
    assert.equal(r.mode, 'tailscale');
  }
});

test('https 擋 IP 和短名稱', () => {
  assert.match(parseHostInput('https://100.64.1.2:7443').error, /不能用 IP/);
  assert.match(validateHost('my-pc').error, /短名稱/);
  assert.match(parseHostInput('https://[fd7a::1]:7443').error, /不能用 IP/);
});

test('非 ts.net 給警告、7444 給警告', () => {
  assert.ok(validateHost('desk.example.com').warnings.length > 0);
  assert.ok(validateHost(FQDN, 7444).warnings.some((w) => w.includes('7444')));
});

test('直連模式：只接受私有／Tailscale IPv4', () => {
  const r = parseHostInput('100.64.1.2');
  assert.equal(r.mode, 'direct');
  assert.equal(r.port, 7444);
  assert.equal(parseHostInput('http://192.168.1.10:7444').mode, 'direct');
  assert.match(parseHostInput('http://8.8.8.8:7444').error, /私有網段/);
  assert.match(parseHostInput(`http://${FQDN}:7444`).error, /私有網段/);
  assert.ok(isTailscaleIpv4('100.127.0.1'));
  assert.ok(!isTailscaleIpv4('100.128.0.1'));
  assert.ok(isPrivateIpv4('172.31.0.1'));
  assert.ok(!isPrivateIpv4('172.32.0.1'));
  assert.ok(!isPrivateIpv4('010.0.0.1'));
});

test('含 token 的網址一律拒絕，避免存進 App', () => {
  assert.match(parseHostInput('http://100.64.1.2:7444/?token=abc').error, /token/);
  assert.match(parseHostInput('http://100.64.1.2:7444/T/abc').error, /token/);
  assert.match(parseHostInput('https://user:pw@my-pc.example-tailnet.ts.net').error, /帳號密碼/);
});

test('viewerUrl / probeUrl', () => {
  const e = makeEntry({ host: FQDN, port: 7443 });
  assert.equal(viewerUrl(e), `https://${FQDN}:7443/`);
  assert.equal(probeUrl(e, 1), `https://${FQDN}:7443/icon.svg?probe=1`);
  const d = makeEntry({ host: '100.64.1.2', mode: 'direct' });
  assert.equal(viewerUrl(d), 'http://100.64.1.2:7444/');
  assert.equal(canProbeFrom(d, 'https:'), false);
  assert.equal(canProbeFrom(e, 'https:'), true);
});

test('清單增刪、重複擋下', () => {
  const e = makeEntry({ name: '家裡', host: FQDN });
  let { list } = addEntry([], e);
  assert.equal(list.length, 1);
  assert.ok(addEntry(list, e).error);
  list = removeEntry(list, e.id);
  assert.equal(list.length, 0);
});

test('匯入只留白名單欄位、丟掉 token 和壞資料', () => {
  const r = sanitizeImported({
    hosts: [
      { name: 'A', host: FQDN, port: 7443, token: 'secret' },
      { name: 'B', host: '1.2.3.4' },
      { name: 'C', host: '100.64.0.9', mode: 'direct', token: 'x' },
    ],
  });
  assert.equal(r.list.length, 2);
  assert.equal(r.errors.length, 1);
  assert.ok(r.list.every((e) => !('token' in e)));
  assert.ok(!exportList(r.list).includes('secret'));
  assert.ok(sanitizeImported('nope').error);
});

test('平台偵測與檢查清單', () => {
  const android = detectPlatform('Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Mobile Safari/537.36');
  assert.equal(android.os, 'android');
  assert.equal(android.browser, 'chrome');
  const ids = checklist(android).map((i) => i.id);
  assert.ok(ids.includes('android-private-dns'));
  assert.ok(ids.includes('secure-dns'));
  assert.ok(ids.includes('direct-fallback'));

  const iphone = detectPlatform('Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.0 Mobile/15E148 Safari/604.1');
  assert.equal(iphone.os, 'ios');
  assert.equal(iphone.browser, 'safari');
  assert.ok(checklist(iphone).some((i) => i.id === 'ios-dns'));
});
