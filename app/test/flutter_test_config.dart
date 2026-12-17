// SPDX-License-Identifier: AGPL-3.0-only
// 測試預設字型（Ahem）會把文字與圖示畫成方塊，樣張看不出版面。這裡載入真字型（字型檔都不放進 git）：
// - 中文：Noto Sans TC。順序：環境變數 REMOGATE_TEST_FONT → Windows 字型資料夾 → macOS 使用者字型資料夾。
// - 英數 Roboto 與 Material Icons：Flutter SDK 內建的 material_fonts。
// 找不到就略過（版面測試仍有效，只是樣張會有方塊）。
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:remogate/src/ui/app_theme.dart';

Future<void> _load(String family, Iterable<String> paths) async {
  final files = paths.map(File.new).where((f) => f.existsSync()).toList();
  if (files.isEmpty) return;
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
  }
  await loader.load();
}

/// 從 flutter_tester 的位置往上找 SDK 的 material_fonts 資料夾。
String? _materialFontsDir() {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) return '$root/bin/cache/artifacts/material_fonts';
  var d = File(Platform.resolvedExecutable).parent;
  while (d.parent.path != d.path) {
    final m = Directory('${d.path}/artifacts/material_fonts');
    if (m.existsSync()) return m.path;
    d = d.parent;
  }
  return null;
}

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final home = Platform.environment['HOME'] ?? '';
  final cjk = [
    Platform.environment['REMOGATE_TEST_FONT'],
    'C:/Windows/Fonts/NotoSansTC-VF.ttf',
    '$home/Library/Fonts/NotoSansTC-VF.ttf',
  ].whereType<String>().where((p) => File(p).existsSync());
  if (cjk.isNotEmpty) await _load(cjkFallbackFamily, [cjk.first]);

  final m = _materialFontsDir();
  if (m != null) {
    await _load('Roboto', ['regular', 'medium', 'bold'].map((w) => '$m/roboto-$w.ttf'));
    await _load('MaterialIcons', ['$m/materialicons-regular.otf']);
  }
  await testMain();
}
