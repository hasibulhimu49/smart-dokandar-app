/// Storage and sign-in boundaries. The app talks only to these interfaces, so
/// a real backend can replace the on-device implementations later.
library;

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

/// The saved ledger exists but could not be parsed.
class LedgerUnreadable implements Exception {
  const LedgerUnreadable();
}

abstract class LedgerRepository {
  /// Returns the saved ledger, or null when nothing has been saved yet.
  Future<LedgerData?> load();
  Future<void> save(LedgerData data);
  Future<void> clear();
}

/// Keeps the ledger as one JSON document on the device.
class LocalLedgerRepository implements LedgerRepository {
  static const _key = 'ledger_v1';

  @override
  Future<LedgerData?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return LedgerData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Keep the damaged file aside so nothing is silently destroyed, then
      // let the next launch start from an empty ledger.
      await prefs.setString('${_key}_unreadable', raw);
      await prefs.remove(_key);
      throw const LedgerUnreadable();
    }
  }

  @override
  Future<void> save(LedgerData data) async {
    final prefs = await SharedPreferences.getInstance();
    final ok = await prefs.setString(_key, jsonEncode(data.toJson()));
    if (!ok) throw Exception('ledger could not be written');
  }

  @override
  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

/// In-memory ledger storage for tests.
class MemoryLedgerRepository implements LedgerRepository {
  MemoryLedgerRepository([this.data]);
  LedgerData? data;

  @override
  Future<LedgerData?> load() async => data;
  @override
  Future<void> save(LedgerData d) async => data = d;
  @override
  Future<void> clear() async => data = null;
}

class OtpChallenge {
  const OtpChallenge({required this.phone, this.demoCode});
  final String phone;

  /// Set only by the demo implementation, which cannot send a real SMS.
  final String? demoCode;
}

class AuthException implements Exception {
  const AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class AuthRepository {
  /// Phone number of the signed-in shop owner, or null.
  Future<String?> currentPhone();
  Future<OtpChallenge> requestOtp(String phone);

  /// Throws [AuthException] when the code is wrong.
  Future<void> verifyOtp(String phone, String code);
  Future<void> signOut();
}

/// Sign-in without a server: no SMS is sent and the code is fixed. The OTP
/// screen says so openly. Replace with a real implementation before release.
class DemoAuthRepository implements AuthRepository {
  DemoAuthRepository({this.delay = const Duration(milliseconds: 600)});

  static const demoCode = '1234';
  static const _key = 'session_phone';
  final Duration delay;

  @override
  Future<String?> currentPhone() async =>
      (await SharedPreferences.getInstance()).getString(_key);

  @override
  Future<OtpChallenge> requestOtp(String phone) async {
    await Future<void>.delayed(delay);
    return OtpChallenge(phone: phone, demoCode: demoCode);
  }

  @override
  Future<void> verifyOtp(String phone, String code) async {
    await Future<void>.delayed(delay);
    if (code != demoCode) {
      throw const AuthException('কোডটি সঠিক নয়, আবার চেষ্টা করুন');
    }
    await (await SharedPreferences.getInstance()).setString(_key, phone);
  }

  @override
  Future<void> signOut() async =>
      (await SharedPreferences.getInstance()).remove(_key);
}

/// In-memory sign-in for tests.
class MemoryAuthRepository implements AuthRepository {
  MemoryAuthRepository([this.phone]);
  String? phone;

  @override
  Future<String?> currentPhone() async => phone;
  @override
  Future<OtpChallenge> requestOtp(String phone) async =>
      OtpChallenge(phone: phone, demoCode: '1234');
  @override
  Future<void> verifyOtp(String phone, String code) async {
    if (code != '1234') {
      throw const AuthException('কোডটি সঠিক নয়, আবার চেষ্টা করুন');
    }
    this.phone = phone;
  }

  @override
  Future<void> signOut() async => phone = null;
}
