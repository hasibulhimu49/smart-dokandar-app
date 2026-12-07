/// Keeps the last few unexpected errors on the phone so the shopkeeper can
/// send them to support. Nothing leaves the phone unless they send it.
///
/// An entry holds the time, the kind of error and where in the code it
/// happened. Error messages are left out, because they can quote what was
/// on screen; only the framework's own layout and build messages are kept.
library;

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ErrorEntry {
  const ErrorEntry({required this.at, required this.what, this.where = ''});

  final DateTime at;
  final String what;
  final String where;

  Map<String, dynamic> toJson() => {
    'at': at.toIso8601String(),
    'what': what,
    'where': where,
  };

  static ErrorEntry? fromJson(Object? j) {
    if (j is! Map) return null;
    final at = DateTime.tryParse(j['at'] as String? ?? '');
    final what = j['what'];
    if (at == null || what is! String) return null;
    return ErrorEntry(at: at, what: what, where: j['where'] as String? ?? '');
  }
}

/// Turns an error into a log entry without copying user data into it.
ErrorEntry describeError(Object error, StackTrace? stack, {DateTime? now}) {
  var what = error.runtimeType.toString();
  if (error is FlutterError) {
    // Written by the framework about widgets and layout, not about data.
    final first = error.message.split('\n').first.trim();
    what = '$what: ${first.length > 160 ? first.substring(0, 160) : first}';
  }
  final frames = (stack?.toString() ?? '')
      .split('\n')
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
  final own = frames.where((l) => l.contains('package:smartdokandar_app'));
  final shown = (own.isNotEmpty ? own : frames).take(6).join('\n');
  return ErrorEntry(at: now ?? DateTime.now(), what: what, where: shown);
}

class ErrorLog {
  static const _key = 'error_log_v1';
  static const maxEntries = 50;

  /// Newest first. Empty when nothing was recorded or storage is unavailable.
  static Future<List<ErrorEntry>> read() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null) return const [];
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return [for (final j in list) ?ErrorEntry.fromJson(j)];
    } catch (_) {
      return const [];
    }
  }

  /// Never throws: a failure to log must not become a second error.
  static Future<void> record(
    Object error,
    StackTrace? stack, {
    DateTime? now,
  }) async {
    try {
      final entry = describeError(error, stack, now: now);
      final next = [entry, ...await read()].take(maxEntries).toList();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode([for (final e in next) e.toJson()]),
      );
    } catch (_) {}
  }

  static Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }

  /// The text the shopkeeper sends to support.
  static String report(List<ErrorEntry> entries, {required String version}) {
    final b = StringBuffer()
      ..writeln('Smart Dokandar $version — problem report')
      ..writeln('${entries.length} error(s)');
    for (final e in entries) {
      b
        ..writeln('—')
        ..writeln(e.at.toIso8601String())
        ..writeln(e.what);
      if (e.where.isNotEmpty) b.writeln(e.where);
    }
    return b.toString().trim();
  }
}

/// Sends uncaught errors to [ErrorLog] and then on to whatever handled them
/// before, so nothing is hidden while developing.
void installErrorLog() {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    ErrorLog.record(details.exception, details.stack);
    previous?.call(details);
  };
  final previousAsync = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stack) {
    ErrorLog.record(error, stack);
    return previousAsync?.call(error, stack) ?? false;
  };
}
