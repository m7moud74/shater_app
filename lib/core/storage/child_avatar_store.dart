import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Local fallback for child avatar choices.
///
/// The current backend stores nickname/birthdate only, so avatar selection is
/// kept on-device and merged into API responses.
class ChildAvatarStore {
  ChildAvatarStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'shater.child_avatars';
  final FlutterSecureStorage _storage;

  Future<Map<String, int>> read() async {
    String? raw;
    try {
      raw = await _storage.read(key: _key).timeout(const Duration(seconds: 2));
    } catch (_) {
      return const {};
    }
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      final out = <String, int>{};
      for (final entry in decoded.entries) {
        final key = entry.key.toString();
        final value = entry.value;
        final index = value is num ? value.toInt() : int.tryParse('$value');
        if (key.isNotEmpty && index != null) out[key] = index;
      }
      return out;
    } catch (_) {
      return const {};
    }
  }

  Future<int?> readFor(String childId) async {
    final map = await read();
    return map[childId];
  }

  Future<void> writeFor(String childId, int avatarIndex) async {
    try {
      final map = {...await read(), childId: avatarIndex};
      await _storage
          .write(key: _key, value: jsonEncode(map))
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // Local avatar persistence is best-effort and must not block profile saves.
    }
  }
}
