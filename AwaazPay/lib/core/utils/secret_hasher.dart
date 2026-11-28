import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// Salted, iterated SHA-256 for PINs and demo passwords. Never stores plaintext.
/// (Production should verify PINs server-side with rate limiting.)
class SecretHasher {
  static const _iterations = 3000;

  static String hash(String secret, {String? salt}) {
    final s = salt ?? _newSalt();
    final saltBytes = utf8.encode(s);
    var dg = sha256.convert(utf8.encode('$s:$secret'));
    for (var i = 0; i < _iterations; i++) {
      dg = sha256.convert([...dg.bytes, ...saltBytes]);
    }
    return '$s:$dg';
  }

  static bool verify(String secret, String stored) {
    final i = stored.indexOf(':');
    if (i <= 0) return false;
    return hash(secret, salt: stored.substring(0, i)) == stored;
  }

  static String _newSalt() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }
}
