import 'package:flutter_test/flutter_test.dart';
import 'package:susun_ayat/core.dart';
import 'package:susun_ayat/logic.dart';

void main() {
  test('angka Arab', () {
    expect(arDigits(12), '١٢');
  });
  test('30 juz terdefinisi', () {
    expect(QuranData.juzStart.length, 30);
  });
  test('pembagian bagian & tanggal', () {
    expect(sections(2, 1, 20).length, 4);
    expect(sections(114, 1, 6).length, 1);
    expect(addDays('2026-12-30', 3), '2027-01-02');
    expect(dayDiff('2026-12-20', '2026-12-27'), 7);
    expect(weekStart('2026-12-20'), '2026-12-14');
  });
  test('istiqamah dengan hari udzur', () {
    final p = <String, dynamic>{'days': <String, dynamic>{}};
    for (final n in [0, 1, 3, 4, 6, 7, 8]) {
      (p['days'] as Map<String, dynamic>)[addDays('2027-01-03', -n)] = 1;
    }
    final si = streakInfo(p, '2027-01-03');
    expect(si.n, 7);
    expect(si.udz, 2);
  });
  test('segmen susun ayat', () {
    final segs = segmentWords(List.generate(10, (i) => 'k$i'), 8, 1);
    expect(segs.length, 2);
    expect(segs.expand((x) => x).length, 10);
  });
  test('arStrip membuang harakat', () {
    expect(arStrip('قُلۡ'), 'قل');
  });
  test('cek suara: bacaan benar membuka semua kata', () {
    const sec = Sec(1, 1, 1);
    final exp = [for (final w in ['قُلۡ', 'أَعُوذُ', 'بِرَبِّ', 'ٱلنَّاسِ']) ExpWord(w, 1, arVariants(w))];
    expect(sec.count, 1);
    final ok = alignWords(exp, arTokens('قل اعوذ برب الناس'), <int>{});
    expect(ok.p, 4);
    expect(ok.st, [1, 1, 1, 1]);
    final skip = alignWords(exp, arTokens('قل برب الناس'), <int>{});
    expect(skip.st, [1, 3, 1, 1]);
    final hint = alignWords(exp, arTokens('قل'), <int>{1});
    expect(hint.st, [1, 2, 0, 0]);
    expect(hint.p, 2);
  });
}
