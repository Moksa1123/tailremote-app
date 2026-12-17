// SPDX-License-Identifier: AGPL-3.0-only
// 主機清單存在裝置本機（shared_preferences）。只存名稱、主機、埠號、模式，絕不存 token。
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'hosts.dart';
import 'remote_input.dart';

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

// ---------- 自訂巨集 ----------

const _macroKey = 'remogate.macros.v1';

class MacroStore {
  Future<List<Macro>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_macroKey);
    if (raw == null) return [...sampleMacros];
    try {
      final data = jsonDecode(raw);
      if (data is! List) return [];
      return [for (final item in data) ?Macro.fromJson(item)];
    } catch (_) {
      return [];
    }
  }

  Future<void> save(List<Macro> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_macroKey, jsonEncode(list.map((m) => m.toJson()).toList()));
  }
}

// ---------- 連線紀錄（只存在本機，最多 50 筆） ----------

const _historyKey = 'remogate.history.v1';
const historyLimit = 50;

class ConnectionRecord {
  const ConnectionRecord({required this.hostId, required this.name, required this.at, required this.seconds, this.rescue = false});
  final String hostId;
  final String name;
  final DateTime at;
  final int seconds;
  final bool rescue;

  Map<String, Object> toJson() => {'hostId': hostId, 'name': name, 'at': at.millisecondsSinceEpoch, 'seconds': seconds, 'rescue': rescue};

  static ConnectionRecord? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final at = raw['at'], seconds = raw['seconds'];
    if (raw['hostId'] is! String || raw['name'] is! String || at is! int || seconds is! int) return null;
    return ConnectionRecord(
      hostId: raw['hostId'] as String,
      name: raw['name'] as String,
      at: DateTime.fromMillisecondsSinceEpoch(at),
      seconds: seconds,
      rescue: raw['rescue'] == true,
    );
  }
}

class HistoryStore {
  Future<List<ConnectionRecord>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyKey);
    if (raw == null) return [];
    try {
      final data = jsonDecode(raw);
      if (data is! List) return [];
      return [for (final item in data) ?ConnectionRecord.fromJson(item)];
    } catch (_) {
      return [];
    }
  }

  /// 新的放最前面。
  Future<void> add(ConnectionRecord r) async {
    final list = [r, ...await load()];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_historyKey, jsonEncode(list.take(historyLimit).map((e) => e.toJson()).toList()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_historyKey);
  }
}
