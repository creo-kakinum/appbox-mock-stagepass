import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// データの保存先を差し替えるためのアダプタ。
/// モック：LocalRepository（端末内に保存。実際のサーバーには接続しない）
/// 本番：APPBOX の会員・配信・クーポン機能と、新規開発するマイクロサービス（参戦記録・取り置き予約）の API に差し替える。
abstract class StateRepository {
  Future<AppState?> load();
  Future<void> save(AppState s);
  Future<void> clear();
}

AppState? parseState(String raw) {
  try {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    if (j['v'] != AppState.version) return null;
    return AppState.fromJson(j);
  } catch (_) {
    return null;
  }
}

class LocalRepository implements StateRepository {
  static const _key = 'stagepass-state-v1';

  @override
  Future<AppState?> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_key);
    return raw == null ? null : parseState(raw);
  }

  @override
  Future<void> save(AppState s) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, jsonEncode(s.toJson()));
  }

  @override
  Future<void> clear() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_key);
  }
}

/// テスト用：保存しない
class MemoryRepository implements StateRepository {
  AppState? _s;
  @override
  Future<AppState?> load() async => _s;
  @override
  Future<void> save(AppState s) async {
    _s = s;
  }
  @override
  Future<void> clear() async {
    _s = null;
  }
}
