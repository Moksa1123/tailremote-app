// SPDX-License-Identifier: AGPL-3.0-only
// 用語表（介面規劃書 §4）：ARB 裡出現禁用詞就失敗。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 禁用詞 → 應該用的詞。
final banned = <RegExp, String>{
  RegExp('主機'): '電腦',
  RegExp(r'\bhost\b', caseSensitive: false): '電腦',
  RegExp('開啟遠端桌面'): '連線',
  RegExp('關閉遠端桌面|中斷'): '結束連線',
  RegExp('(?<!以)可連線|可以連(?!線)|連得到'): '可以連線／連不上',
  RegExp('DNS 救援模式|救援模式'): '可以連線（備用路線）',
  RegExp('尚未檢查|還沒檢查過'): '還沒檢查',
  RegExp('熱鍵|快速鍵'): '快捷鍵',
  RegExp(r'重新載入|\breload\b', caseSensitive: false): '重新整理',
  RegExp('測試'): '診斷',
};

/// 只能出現在「詳細資料」類字串（key 以 detail 開頭或在這個清單）的技術詞。
final technical = RegExp(r'\b(TLS|ACL|P2P|token)\b|HTTP \d{3}');
const technicalAllowed = {'fallbackRouteExplain'};

void main() {
  final files = Directory('lib/l10n').listSync().whereType<File>().where((f) => f.path.endsWith('.arb')).toList();

  test('找得到 ARB 檔', () => expect(files, isNotEmpty));

  for (final f in files) {
    test('${f.uri.pathSegments.last} 沒有禁用詞', () {
      final map = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      final problems = <String>[];
      map.forEach((key, value) {
        if (key.startsWith('@') || value is! String) return;
        banned.forEach((re, use) {
          final m = re.firstMatch(value);
          if (m != null) problems.add('$key：「${m[0]}」改用「$use」');
        });
        if (!key.startsWith('detail') && !technicalAllowed.contains(key) && technical.hasMatch(value)) {
          problems.add('$key：技術詞只放在詳細資料');
        }
      });
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }
}
