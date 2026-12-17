// SPDX-License-Identifier: AGPL-3.0-only
// 主機清單存在裝置本機（shared_preferences）。只存名稱、主機、埠號、模式，絕不存 token。
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'hosts.dart';

const _key = 'remogate.hosts.v1';

class HostStore {
  Future<List<HostEntry>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    try {
      final data = jsonDecode(raw);
      if (data is! List) return [];
      final out = <HostEntry>[];
      for (final item in data) {
        final e = HostEntry.fromJson(item);
        if (e != null && !out.any((x) => x.id == e.id)) out.add(e);
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<HostEntry> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(list.map((e) => e.toJson()).toList()));
  }
}
