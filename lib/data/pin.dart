/// PIN storage. PINs are never kept as typed: only a salted, repeatedly
/// hashed form is saved, so reading the saved data does not reveal the PIN.
library;

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

const _prefix = 'h1';
const _rounds = 5000;

String _digest(String salt, String pin) {
  List<int> bytes = utf8.encode('$salt:$pin');
  for (var i = 0; i < _rounds; i++) {
    bytes = sha256.convert(bytes).bytes;
  }
  return base64Url.encode(bytes);
}

/// Returns the value to store for [pin].
String hashPin(String pin) {
  final rnd = Random.secure();
  final salt = base64Url.encode(List.generate(12, (_) => rnd.nextInt(256)));
  return '$_prefix|$salt|${_digest(salt, pin)}';
}

/// True when [stored] was saved by an older version that kept the PIN as typed.
bool isLegacyPin(String stored) => !stored.startsWith('$_prefix|');

/// Whether [pin] is the PIN behind [stored].
bool pinMatches(String? stored, String pin) {
  if (stored == null || pin.isEmpty) return false;
  if (isLegacyPin(stored)) return stored == pin;
  final parts = stored.split('|');
  if (parts.length != 3) return false;
  return _digest(parts[1], pin) == parts[2];
}
