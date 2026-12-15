import 'package:abinci/core/errors/app_exception.dart';
import 'package:abinci/core/utils/date_keys.dart';
import 'package:abinci/core/utils/formatters.dart';
import 'package:abinci/core/utils/ids.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppException', () {
    test(
      'toString renvoie le message français (compatibilité écrans existants)',
      () {
        final e = AppException.insufficientBalance();
        expect(e.toString(), 'Solde insuffisant. Rechargez auprès du gérant.');
        expect(e.toString().replaceFirst('Exception: ', ''), e.message);
        expect(e.code, AppErrorCode.insufficientBalance);
      },
    );

    test('userMessage masque les erreurs inconnues', () {
      expect(userMessage(AppException.outOfStock()), 'Ce repas est épuisé.');
      expect(
        userMessage(StateError('détail technique')),
        'Une erreur est survenue. Réessayez.',
      );
    });
  });

  group('dates', () {
    test('clé de jour et lecture', () {
      expect(dateKeyOf(DateTime(2026, 12, 3)), '2026-12-03');
      expect(parseDateKey('2026-12-13'), DateTime(2026, 12, 13));
      expect(isValidDateKey('2026-12-13'), isTrue);
      expect(isValidDateKey('13/12/2026'), isFalse);
    });

    test('lastDayKeys est chronologique et finit aujourd\'hui', () {
      final keys = lastDayKeys(3, now: DateTime(2026, 12, 1, 15));
      expect(keys, ['2026-11-29', '2026-11-30', '2026-12-01']);
    });

    test('readDate accepte DateTime, ISO, null et un objet avec toDate()', () {
      expect(readDate(null), isNull);
      expect(readDate('2026-12-13T10:00:00'), DateTime(2026, 12, 13, 10));
      expect(
        readDate(_FakeTimestamp(DateTime(2026, 1, 2))),
        DateTime(2026, 1, 2),
      );
      expect(readDate(42), isNull);
    });
  });

  group('identifiants', () {
    test('generateUuidV4 produit des UUID v4 valides et uniques', () {
      final ids = {for (var i = 0; i < 200; i++) generateUuidV4()};
      expect(ids.length, 200);
      for (final id in ids) {
        expect(isUuidV4(id), isTrue);
      }
    });

    test('la référence a le format AB-yyMMdd-XXXX', () {
      final ref = generateReference(now: DateTime(2026, 12, 12));
      expect(ref, matches(RegExp(r'^AB-261212-[A-Z2-9]{4}$')));
    });
  });

  test('formatFcfa groupe les milliers', () {
    expect(formatFcfa(500), '500 FCFA');
    expect(formatFcfa(125000), '125\u00A0000 FCFA');
  });
}

class _FakeTimestamp {
  _FakeTimestamp(this._d);
  final DateTime _d;
  DateTime toDate() => _d;
}
