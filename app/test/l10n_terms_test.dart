// SPDX-License-Identifier: AGPL-3.0-only
// 用語表與排版（介面規劃書 §4）：ARB 裡出現禁用詞、技術詞、排版錯誤就失敗；
// 新介面（lib/src/ui）不准寫死中文字串，一律走 L10n。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 禁用詞 → 應該用的詞。
final banned = <RegExp, String>{
  RegExp('主機'): '電腦',
  RegExp(r'\bhost\b', caseSensitive: false): '電腦',
  RegExp('開啟遠端桌面'): '連線',
  RegExp('關閉遠端桌面|中斷'): '結束連線',
  RegExp('可連線|可以連(?!線)|連得到'): '可以連線',
  RegExp('無法連線|連不到|連線失敗'): '連不上',
  RegExp('救援模式'): '可以連線（備用路線）',
  RegExp('尚未檢查|還沒檢查過'): '還沒檢查',
  // 「檢查」只准出現在狀態「還沒檢查」「檢查中」；動詞一律用「診斷」。
  RegExp('(?<!還沒)檢查(?!中)'): '診斷',
  RegExp('測試'): '診斷',
  RegExp('熱鍵|快速鍵'): '快捷鍵',
  RegExp(r'重新載入|\breload\b', caseSensitive: false): '重新整理',
};

/// 只能出現在「詳細資料」類字串的技術詞。
/// 允許的地方：key 以 detail 開頭（詳細資料）、url 開頭（網址格式錯誤，本來就得講網址）、或列在 [technicalAllowed]。
/// 「私人 DNS」是 Android 設定的名稱，使用者要照著找，所以不算。
final technical = RegExp(r'\b(TLS|ACL|P2P|token|(?<!私人 )DNS|MagicDNS|IP)\b|HTTP \d{3}', caseSensitive: false);
const technicalAllowed = {'fallbackRouteExplain'};
const technicalAllowedPrefixes = ['detail', 'url'];

const _cjk = r'[\u3400-\u9fff]';

/// 排版：中文與英數之間要有半形空格；英數一律半形。
final spacing = RegExp('$_cjk[A-Za-z0-9]|[A-Za-z0-9]$_cjk');
final fullWidthAlnum = RegExp(r'[\uff10-\uff19\uff21-\uff3a\uff41-\uff5a]');

List<String> checkArbValue(String key, String value) {
  final problems = <String>[];
  banned.forEach((re, use) {
    final m = re.firstMatch(value);
    if (m != null) problems.add('$key：「${m[0]}」改用「$use」');
  });
  if (!technicalAllowedPrefixes.any(key.startsWith) && !technicalAllowed.contains(key) && technical.hasMatch(value)) {
    problems.add('$key：技術詞只放在詳細資料');
  }
  final s = spacing.firstMatch(value);
  if (s != null) problems.add('$key：「${s[0]}」中文與英數之間要空一格');
  if (fullWidthAlnum.hasMatch(value)) problems.add('$key：英數要用半形');
  return problems;
}

void main() {
  group('規則本身', () {
    test('禁用詞抓得到、合法用語不誤判', () {
      expect(checkArbValue('a', '重新檢查'), isNotEmpty);
      expect(checkArbValue('a', '所以可連線'), isNotEmpty);
      expect(checkArbValue('a', '無法連線'), isNotEmpty);
      expect(checkArbValue('a', 'DNS 查不到'), isNotEmpty);
      expect(checkArbValue('a', '工作室Mac'), isNotEmpty);
      expect(checkArbValue('a', '延遲３２毫秒'), isNotEmpty);
      for (final ok in ['可以連線', '還沒檢查', '檢查中', '可以連線・{ms} 毫秒', '連不上・點看原因', 'RemoGate 遙控門']) {
        expect(checkArbValue('a', ok), isEmpty, reason: ok);
      }
      expect(checkArbValue('detailDns', 'DNS 查不到'), isEmpty);
    });
  });

  final files = Directory('lib/l10n').listSync().whereType<File>().where((f) => f.path.endsWith('.arb')).toList();

  test('找得到 ARB 檔', () => expect(files, isNotEmpty));

  for (final f in files) {
    test('${f.uri.pathSegments.last} 沒有禁用詞與排版錯誤', () {
      final map = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final problems = <String>[];
      map.forEach((key, value) {
        if (key.startsWith('@') || value is! String) return;
        problems.addAll(checkArbValue(key, value));
      });
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  test('lib/src/ui 沒有寫死的中文字串', () {
    final literal = RegExp('''(['"])[^'"]*$_cjk''');
    final problems = <String>[];
    for (final f in Directory('lib/src/ui').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final code = lines[i].split('//').first; // 註解可以寫中文
        if (literal.hasMatch(code)) problems.add('${f.path}:${i + 1}');
      }
    }
    expect(problems, isEmpty, reason: '改用 L10n：\n${problems.join('\n')}');
  });
}
