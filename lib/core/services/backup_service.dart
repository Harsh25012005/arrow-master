import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Result of trying to restore a backup code.
enum RestoreResult { ok, invalidCode, damagedCode, wrongVersion }

/// Moves all game progress between phones with a copy-paste "transfer code"
/// (no account or server needed).
///
/// Code format: `AMB1.<base64url JSON>.<checksum>`. The JSON maps every saved
/// `am_*` setting to `[type, value]`. Generated level caches are skipped.
abstract final class BackupService {
  static const String _prefix = 'AMB1';
  static const int _version = 1;

  static bool _include(String key) =>
      key.startsWith('am_') && !key.startsWith('am_lvl_cache');

  /// Small rolling checksum (catches cut-off or mistyped codes).
  static String _checksum(String s) {
    var a = 1;
    var b = 0;
    for (final c in s.codeUnits) {
      a = (a + c) % 65521;
      b = (b + a) % 65521;
    }
    return ((b << 16) | a).toRadixString(16).padLeft(8, '0');
  }

  /// Builds a transfer code containing all of this phone's progress.
  static String export(SharedPreferences prefs) {
    final data = <String, List<Object>>{};
    for (final key in prefs.getKeys().toList()..sort()) {
      if (!_include(key)) continue;
      final v = prefs.get(key);
      if (v is bool) {
        data[key] = <Object>['b', v];
      } else if (v is int) {
        data[key] = <Object>['i', v];
      } else if (v is double) {
        data[key] = <Object>['d', v];
      } else if (v is String) {
        data[key] = <Object>['s', v];
      } else if (v is List) {
        data[key] = <Object>['l', v.map((e) => e.toString()).toList()];
      }
    }
    final body = base64Url.encode(
      utf8.encode(jsonEncode(<String, Object>{'v': _version, 'd': data})),
    );
    return '$_prefix.$body.${_checksum(body)}';
  }

  /// Checks a pasted code without changing anything.
  static RestoreResult validate(String raw) => _decode(raw).result;

  static ({RestoreResult result, Map<String, dynamic>? data}) _decode(
    String raw,
  ) {
    final code = raw.replaceAll(RegExp(r'\s'), '');
    final parts = code.split('.');
    if (parts.length != 3 || parts[0] != _prefix) {
      return (result: RestoreResult.invalidCode, data: null);
    }
    if (_checksum(parts[1]) != parts[2]) {
      return (result: RestoreResult.damagedCode, data: null);
    }
    try {
      final json =
          jsonDecode(utf8.decode(base64Url.decode(parts[1])))
              as Map<String, dynamic>;
      if (json['v'] != _version) {
        return (result: RestoreResult.wrongVersion, data: null);
      }
      return (
        result: RestoreResult.ok,
        data: json['d'] as Map<String, dynamic>,
      );
    } catch (_) {
      return (result: RestoreResult.damagedCode, data: null);
    }
  }

  /// Replaces this phone's progress with the code's. Nothing is changed
  /// unless the code is complete and valid.
  static Future<RestoreResult> restore(
    SharedPreferences prefs,
    String raw,
  ) async {
    final decoded = _decode(raw);
    final data = decoded.data;
    if (decoded.result != RestoreResult.ok || data == null) {
      return decoded.result;
    }
    // Validate every entry before touching saved progress.
    final entries = <MapEntry<String, List<dynamic>>>[];
    for (final e in data.entries) {
      final v = e.value;
      if (!_include(e.key) || v is! List || v.length != 2 || v[0] is! String) {
        return RestoreResult.damagedCode;
      }
      entries.add(MapEntry(e.key, v));
    }

    for (final key in prefs.getKeys().toList()) {
      if (_include(key)) await prefs.remove(key);
    }
    for (final e in entries) {
      final type = e.value[0] as String;
      final value = e.value[1];
      switch (type) {
        case 'b':
          await prefs.setBool(e.key, value as bool);
        case 'i':
          await prefs.setInt(e.key, (value as num).toInt());
        case 'd':
          await prefs.setDouble(e.key, (value as num).toDouble());
        case 's':
          await prefs.setString(e.key, value as String);
        case 'l':
          await prefs.setStringList(
            e.key,
            (value as List).map((x) => x.toString()).toList(),
          );
      }
    }
    return RestoreResult.ok;
  }
}
