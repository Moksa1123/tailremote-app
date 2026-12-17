// SPDX-License-Identifier: AGPL-3.0-only
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:remogate/src/checklist.dart';
import 'package:remogate/src/dns_rescue.dart';
import 'package:remogate/src/hosts.dart';
import 'package:remogate/src/magicdns.dart';
import 'package:remogate/src/remote_input.dart';
import 'package:remogate/src/remote_keys.dart';

const fqdn = 'my-pc.example-tailnet.ts.net';

void main() {
  group('網址解析', () {
    test('完整網址、host:port、裸名稱', () {
      for (final input in ['https://$fqdn:7443/', '$fqdn:7443', fqdn, '  ${fqdn.toUpperCase()}  ']) {
        final r = parseHostInput(input);
        expect(r.ok, isTrue, reason: input);
        expect(r.host, fqdn);
        expect(r.port, 7443);
        expect(r.mode, HostMode.tailscale);
      }
    });

    test('https 擋 IP 和短名稱', () {
      expect(parseHostInput('https://100.64.1.2:7443').error, UrlIssue.httpsWithIp);
      final short = validateHost('my-pc');
      expect(short.error, UrlIssue.shortName);
      expect(short.subject, 'my-pc');
    });

    test('直連模式只接受私有／Tailscale IPv4', () {
      final r = parseHostInput('100.64.1.2');
      expect(r.mode, HostMode.direct);
      expect(r.port, 7444);
      expect(parseHostInput('http://192.168.1.10:7444').mode, HostMode.direct);
      expect(parseHostInput('http://8.8.8.8:7444').error, UrlIssue.httpNeedsPrivateIp);
      expect(parseHostInput('http://$fqdn:7444').error, UrlIssue.httpNeedsPrivateIp);
      expect(isTailscaleIpv4('100.127.0.1'), isTrue);
      expect(isTailscaleIpv4('100.128.0.1'), isFalse);
      expect(isPrivateIpv4('010.0.0.1'), isFalse);
    });

    test('含 token 或帳密的網址一律拒絕', () {
      expect(parseHostInput('http://100.64.1.2:7444/?token=abc').error, UrlIssue.hasToken);
      expect(parseHostInput('http://100.64.1.2:7444/T/abc').error, UrlIssue.tokenLink);
      expect(parseHostInput('https://user:pw@$fqdn').error, UrlIssue.hasCredentials);
    });

    test('序列化只留白名單欄位', () {
      final e = HostEntry.fromJson({'name': 'A', 'host': fqdn, 'port': 7443, 'token': 'secret'})!;
      expect(e.toJson().containsKey('token'), isFalse);
      expect(e.viewerUri.toString(), 'https://$fqdn:7443/');
      expect(HostEntry.fromJson({'host': '1.2.3.4'}), isNull);
      final d = HostEntry.fromJson({'host': '100.64.0.9', 'mode': 'direct'})!;
      expect(d.viewerUri.toString(), 'http://100.64.0.9:7444/');
    });
  });

  group('MagicDNS 封包', () {
    test('查詢封包格式', () {
      final q = buildQuery('a.b', 0x1234);
      expect(q.sublist(0, 2), [0x12, 0x34]);
      expect(q.sublist(12), [1, 97, 1, 98, 0, 0, 1, 0, 1]);
    });

    test('解析 A 記錄（含名稱壓縮）', () {
      final q = buildQuery('a.b', 7);
      final resp = BytesBuilder()
        ..add([0, 7, 0x81, 0x80, 0, 1, 0, 1, 0, 0, 0, 0])
        ..add(q.sublist(12))
        ..add([0xc0, 12, 0, 1, 0, 1, 0, 0, 0, 60, 0, 4, 100, 64, 1, 2]);
      final out = parseAnswers(resp.toBytes(), 7);
      expect(out.single.address, '100.64.1.2');
      expect(parseAnswers(Uint8List.fromList([0, 8, 0, 0]), 7), isEmpty);
    });
  });

  group('遠端輸入', () {
    test('快捷鍵依主機作業系統', () {
      final mac = shortcutsFor(HostOs.macos).firstWhere((s) => s.label == '複製');
      expect(mac.combo.mods, [Mod.meta]);
      final win = shortcutsFor(HostOs.windows).firstWhere((s) => s.label == '複製');
      expect(win.combo.mods, [Mod.ctrl]);
      expect(shortcutsFor(HostOs.windows).any((s) => s.label == 'Ctrl+Alt+Del'), isTrue);
      expect(hostOsFrom('macos'), HostOs.macos);
      expect(hostOsFrom(null), HostOs.windows);
    });

    test('JS 呼叫會跳脫字串', () {
      expect(keysJsCall(strokesFor(const KeyCombo('KeyC', [Mod.ctrl]))), contains('keys([[1,"ControlLeft",true,false,false,false]'));
      expect(textJsCall('中文"\n'), contains(r'text("中文\"\n")'));
      expect(bridgeJs, contains('softKeyboard'));
    });
  });

  group('巨集', () {
    test('按鍵組合寫法', () {
      final c = parseCombo('Ctrl+Shift+Esc')!;
      expect(c.code, 'Escape');
      expect(c.mods, [Mod.ctrl, Mod.shift]);
      expect(parseCombo('Cmd+Space')!.mods, [Mod.meta]);
      expect(parseCombo('Win')!.code, 'MetaLeft');
      expect(parseCombo('f5')!.code, 'F5');
      expect(parseCombo('Alt+4')!.code, 'Digit4');
      expect(parseCombo('NumpadEnter')!.code, 'NumpadEnter');
      expect(parseCombo('Ctrl+Shift'), isNull);
      expect(parseCombo('Ctrl+Ctrl+A'), isNull);
      expect(parseCombo('Foo+A'), isNull);
      expect(parseCombo('ctrl+++'), isNull);
    });

    test('巨集腳本', () {
      final p = parseMacro('# 開記事本\nWin+R\nwait: 400\ntext: notepad 中文\nEnter\n');
      expect(p.error, isNull);
      expect(p.steps.length, 4);
      expect((p.steps[1] as WaitStep).ms, 400);
      expect((p.steps[2] as TextStep).text, 'notepad 中文');
      expect(parseMacro('wait: 99999').error, contains('第 1 行'));
      expect(parseMacro('Ctrl+A\n???').error, contains('第 2 行'));
      expect(parseMacro('').error, isNotNull);
      for (final m in sampleMacros) {
        expect(parseMacro(m.script).error, isNull, reason: m.name);
      }
      expect(Macro.fromJson({'name': 'x', 'script': 'Ctrl+A'})?.name, 'x');
      expect(Macro.fromJson({'name': 'x', 'script': '???'}), isNull);
    });

    test('媒體鍵', () {
      expect(mediaShortcuts.map((s) => s.combo.code), containsAll(['AudioVolumeUp', 'AudioVolumeDown', 'AudioVolumeMute', 'MediaPlayPause']));
    });
  });

  test('DNS 救援代理只接受 CONNECT', () {
    expect(parseConnectLine('CONNECT my-pc.example-tailnet.ts.net:7443 HTTP/1.1'), ('my-pc.example-tailnet.ts.net', 7443));
    expect(parseConnectLine('GET / HTTP/1.1'), isNull);
    expect(parseConnectLine('CONNECT host:99999 HTTP/1.1'), isNull);
    expect(parseConnectLine('CONNECT a b:1 HTTP/1.1'), isNull);
  });

  test('Android 檢查清單包含私人 DNS 與直連備案', () {
    final ids = checklistFor('android').map((c) => c.id).toList();
    expect(ids, containsAll(['android-private-dns', 'direct-fallback']));
    expect(checklistFor('macos').map((c) => c.id), contains('macos-dns'));
  });
}
