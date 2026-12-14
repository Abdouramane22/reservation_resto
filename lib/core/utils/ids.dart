import 'dart:math';

final Random _secure = Random.secure();

/// UUID v4 généré avec un générateur cryptographiquement sûr.
String generateUuidV4([Random? random]) {
  final r = random ?? _secure;
  final bytes = List<int>.generate(16, (_) => r.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
  bytes[8] = (bytes[8] & 0x3f) | 0x80; // variante RFC 4122
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

final RegExp uuidV4Regex = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
);

bool isUuidV4(String value) => uuidV4Regex.hasMatch(value);

const _refAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Référence lisible affichée à l'étudiant et à l'agent (ex. `AB-261212-K4X9`).
/// Elle sert uniquement à l'affichage : le secret du ticket est le qrToken.
String generateReference({DateTime? now, Random? random}) {
  final d = now ?? DateTime.now();
  final r = random ?? _secure;
  final yy = (d.year % 100).toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  final dd = d.day.toString().padLeft(2, '0');
  final suffix = List.generate(
    4,
    (_) => _refAlphabet[r.nextInt(_refAlphabet.length)],
  ).join();
  return 'AB-$yy$mm$dd-$suffix';
}
