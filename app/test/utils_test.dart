import 'package:app/utils/formatters.dart';
import 'package:app/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // intl puts a narrow no-break space (U+202F) before AM/PM, so "PM" never
  // wraps onto its own line. It looks like a normal space but isn't one.
  final gap = String.fromCharCode(0x202F);

  group('formatTime (stored 24-hour, shown 12-hour)', () {
    test('evening', () => expect(formatTime('20:00'), '8:00${gap}PM'));
    test('midnight', () => expect(formatTime('00:30'), '12:30${gap}AM'));
    test('noon', () => expect(formatTime('12:00'), '12:00${gap}PM'));
  });

  group('toHhMm', () {
    test('pads to two digits', () => expect(toHhMm(8, 5), '08:05'));
    test('sorts in time order', () {
      final times = [toHhMm(20, 0), toHhMm(8, 0), toHhMm(13, 30)]..sort();
      expect(times, ['08:00', '13:30', '20:00']);
    });
  });

  test('dateKey', () => expect(dateKey(DateTime(2026, 12, 6)), '2026-12-06'));

  group('validators', () {
    test('required field', () {
      expect(validateRequired('', 'the dose'), 'Enter the dose');
      expect(validateRequired('   ', 'the dose'), 'Enter the dose');
      expect(validateRequired('500 mg', 'the dose'), isNull);
    });
    test('email (TC01)', () {
      expect(validateEmail(''), 'Enter your email');
      expect(validateEmail('not-an-email'), 'Enter a valid email address');
      expect(validateEmail('a@b.com'), isNull);
    });
    test('password', () {
      expect(validatePassword('12345'), 'Use at least 6 characters');
      expect(validatePassword('123456'), isNull);
    });
    test('times (TC02)', () {
      expect(validateTimes([]), 'Add at least one time');
      expect(validateTimes(null), 'Add at least one time');
      expect(validateTimes(['08:00']), isNull);
    });
  });
}
