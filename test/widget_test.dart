import 'package:flutter_test/flutter_test.dart';
import 'package:susun_ayat/core.dart';

void main() {
  test('angka Arab', () {
    expect(arDigits(12), '١٢');
  });
  test('30 juz terdefinisi', () {
    expect(QuranData.juzStart.length, 30);
  });
}
