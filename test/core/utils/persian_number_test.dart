import 'package:flutter_test/flutter_test.dart';
import 'package:tikdone_app/core/utils/persian_number.dart';

void main() {
  group('toPersianNumber', () {
    test('converts all English digits to Persian digits', () {
      expect(toPersianNumber('0123456789'), '۰۱۲۳۴۵۶۷۸۹');
    });

    test('converts numbers inside mixed Persian text and formats', () {
      expect(toPersianNumber('امروز، 15 فروردین'), 'امروز، ۱۵ فروردین');
      expect(toPersianNumber('09:05'), '۰۹:۰۵');
      expect(toPersianNumber('1404/12/06'), '۱۴۰۴/۱۲/۰۶');
      expect(toPersianNumber('نسخه 1.0.0'), 'نسخه ۱.۰.۰');
      expect(toPersianNumber('75٪'), '۷۵٪');
    });

    test('accepts int and double inputs directly', () {
      expect(toPersianNumber(42), '۴۲');
      expect(toPersianNumber(3.5), '۳.۵');
    });

    test('converts Arabic-Indic digits as well', () {
      expect(toPersianNumber('٠١٢٣٤٥٦٧٨٩'), '۰۱۲۳۴۵۶۷۸۹');
    });

    test('preserves strings without digits', () {
      expect(toPersianNumber('سلام تیک‌دان'), 'سلام تیک‌دان');
      expect(toPersianNumber(''), '');
    });
  });
}
