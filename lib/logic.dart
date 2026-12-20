import 'dart:math';

import 'core.dart';

// ---------- tanggal ----------
const kIntervals = [1, 2, 4, 7, 14, 30];
final Random rng = Random();

String fmtDate(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime _noon(String ds) => DateTime.parse('${ds}T12:00:00');
String addDays(String ds, int n) => fmtDate(_noon(ds).add(Duration(days: n)));
int dayDiff(String a, String b) => (_noon(b).difference(_noon(a)).inHours / 24).round();
String weekStart(String ds) => addDays(ds, -(_noon(ds).weekday - 1));

// ---------- bagian hafalan ----------
class Sec {
  final int s;
  final int a;
  final int b;
  const Sec(this.s, this.a, this.b);
  String get key => '$s:$a-$b';
  int get count => b - a + 1;
}

Sec parseKey(String k) {
  final p = k.split(':');
  final r = p[1].split('-');
  return Sec(int.parse(p[0]), int.parse(r[0]), int.parse(r[1]));
}

List<Sec> sections(int s, int a, int b) {
  final n = b - a + 1;
  if (n <= 8) return [Sec(s, a, b)];
  final parts = (n / 5).ceil();
  final size = (n / parts).ceil();
  final out = <Sec>[];
  for (var x = a; x <= b; x += size) {
    out.add(Sec(s, x, min(b, x + size - 1)));
  }
  return out;
}

String secLabel(String key) {
  final c = parseKey(key);
  final s = QuranData.surah(c.s);
  return (c.a == 1 && c.b == s.ayat.length) ? s.name : '${s.name} ${c.a}–${c.b}';
}

List<Ayah> ayatOf(Sec c) => QuranData.surah(c.s).ayat.sublist(c.a - 1, c.b);

// ---------- memori (pengulangan berjarak) ----------
Map<String, dynamic> _map(Map<String, dynamic> p, String field) {
  final v = p[field];
  if (v is Map<String, dynamic>) return v;
  final m = <String, dynamic>{};
  p[field] = m;
  return m;
}

Map<String, dynamic> memOf(Map<String, dynamic> p) => _map(p, 'mem');
Map<String, dynamic> daysOf(Map<String, dynamic> p) => _map(p, 'days');
Map<String, dynamic> progOf(Map<String, dynamic> p) => _map(p, 'prog');
Map<String, dynamic> gmissOf(Map<String, dynamic> p) => _map(p, 'gmiss');
int _int(dynamic v, [int d = 0]) => v is num ? v.toInt() : d;
int _box(dynamic v) => min(5, max(0, _int(v)));

void toggleHafalan(AppState app, Map<String, dynamic> p, int s, int a, int b, {bool? force}) {
  final mem = memOf(p);
  final keys = sections(s, a, b).map((c) => c.key).toList();
  final allOn = keys.every(mem.containsKey);
  final on = force ?? !allOn;
  for (final k in keys) {
    if (on) {
      mem.putIfAbsent(k, () => <String, dynamic>{'box': 0, 'due': app.today});
    } else {
      mem.remove(k);
    }
  }
  app.save();
}

/// r: 'l' lancar, 'r' ragu, 'x' lupa
void applyResult(AppState app, Map<String, dynamic> p, String key, String r, List<int> weak, {bool noDay = false}) {
  final mem = memOf(p);
  final today = app.today;
  final old = mem[key];
  var wasDue = false;
  var iv = 0;
  if (old is Map<String, dynamic>) {
    wasDue = old['last'] == 'l' && '${old['due']}'.compareTo(today) <= 0;
    iv = kIntervals[_box(old['box'])];
  }
  final Map<String, dynamic> m = old is Map<String, dynamic> ? old : <String, dynamic>{'box': 0, 'due': today};
  mem[key] = m;
  var box = _box(m['box']);
  if (r == 'l') {
    box = m['last'] != null ? min(5, box + 1) : 1;
  } else if (r == 'x') {
    box = 0;
  }
  m['box'] = box;
  m['due'] = addDays(today, r == 'l' ? kIntervals[box] : 1);
  m['last'] = r;
  m['at'] = DateTime.now().millisecondsSinceEpoch;
  m['weak'] = weak;
  m['n'] = _int(m['n']) + 1;
  if (r == 'l' && wasDue && iv >= 7) m['pass'] = max(_int(m['pass']), iv);
  if (!noDay) {
    final days = daysOf(p);
    days[today] = _int(days[today]) + 1;
  }
  app.save();
}

class StreakInfo {
  final int n;
  final int udz;
  const StreakInfo(this.n, this.udz);
}

/// Istiqamah dengan 2 hari udzur per minggu.
StreakInfo streakInfo(Map<String, dynamic> p, String today) {
  final d = daysOf(p);
  final all = d.keys.toList()..sort();
  if (all.isEmpty) return const StreakInfo(0, 0);
  final first = all.first;
  final used = <String, int>{};
  var cur = _int(d[today]) > 0 ? today : addDays(today, -1);
  var n = 0;
  var broken = false;
  while (cur.compareTo(first) >= 0) {
    if (_int(d[cur]) > 0) {
      n++;
    } else {
      final w = weekStart(cur);
      used[w] = (used[w] ?? 0) + 1;
      if (used[w]! > 2) {
        broken = true;
        break;
      }
    }
    cur = addDays(cur, -1);
  }
  if (broken && n == 0) return const StreakInfo(0, 2);
  return StreakInfo(n, min(2, used[weekStart(today)] ?? 0));
}

List<String> dueList(Map<String, dynamic> p, String today) {
  final mem = memOf(p);
  final keys = mem.keys.where((k) => '${(mem[k] as Map)['due']}'.compareTo(today) <= 0).toList();
  keys.sort((x, y) {
    final mx = mem[x] as Map;
    final my = mem[y] as Map;
    final fx = mx['last'] == 'x' ? 0 : 1;
    final fy = my['last'] == 'x' ? 0 : 1;
    if (fx != fy) return fx - fy;
    final c = '${mx['due']}'.compareTo('${my['due']}');
    if (c != 0) return c;
    return _int(mx['box']) - _int(my['box']);
  });
  return keys;
}

List<String> missionFor(Map<String, dynamic> p, String today) {
  final out = <String>[];
  var ayat = 0;
  for (final k in dueList(p, today)) {
    final c = parseKey(k);
    if (out.isNotEmpty && (ayat + c.count > 24 || out.length >= 4)) break;
    out.add(k);
    ayat += c.count;
  }
  return out;
}

String medal(Map<dynamic, dynamic>? m) {
  final pass = _int(m?['pass']);
  if (pass >= 30) return '🥇';
  if (pass >= 14) return '🥈';
  if (pass >= 7) return '🥉';
  return '';
}

// ---------- bintang, kartu hadiah, air kebun ----------
const kStickers = ['🌙', '⭐', '🕌', '📖', '🐪', '🌴', '🌸', '🍎', '🦋', '🌈', '🍇', '🕋', '🐫', '🌻', '🍯', '🐝', '🦚', '🐳', '🌟', '🏆', '🎁', '🍉', '🌷', '🐞', '🦜', '💎', '👑', '🚀', '🌍', '🎖️'];
const kStarsPerSticker = 6;

int totalStars(Map<String, dynamic> p) => progOf(p).values.fold<int>(0, (x, y) => x + _int(y));
int airOf(Map<String, dynamic> p) => _int(p['air']);

/// Simpan bintang (nilai terbaik per kunci) + air. Mengembalikan kartu hadiah baru, atau ''.
String reward(AppState app, Map<String, dynamic> p, String progKey, int stars, int air) {
  final prog = progOf(p);
  final before = totalStars(p);
  if (stars > _int(prog[progKey])) prog[progKey] = stars;
  p['air'] = airOf(p) + air;
  app.save();
  final n = totalStars(p) ~/ kStarsPerSticker;
  return (n > before ~/ kStarsPerSticker && n <= kStickers.length) ? kStickers[n - 1] : '';
}

void noteMiss(AppState app, Map<String, dynamic> p, Ayah x) {
  final g = gmissOf(p);
  final id = '${x.s}:${x.n}';
  g[id] = _int(g[id]) + 1;
  app.save();
}

// ---------- kebun ----------
class Plant {
  final int stage;
  final String emoji;
  final String fruit;
  final bool haus;
  final bool seed;
  final String text;
  const Plant(this.stage, this.emoji, this.fruit, this.haus, this.seed, this.text);
}

Plant plantOf(Map<dynamic, dynamic> m, String today) {
  if (m['last'] == null) return const Plant(0, '🌰', '', false, true, 'Benih baru');
  final box = _box(m['box']);
  final haus = '${m['due']}'.compareTo(today) <= 0;
  const e = ['🌱', '🌱', '🌿', '🪴', '🌳', '🌳'];
  final pass = _int(m['pass']);
  final fruit = pass >= 30 ? '🍊' : (pass >= 7 || box >= 5 ? '🍎' : '');
  return Plant(max(1, box), e[box], fruit, haus, false, haus ? 'Haus! Siram yuk' : 'Segar · ${dayDiff(today, '${m['due']}')} hari lagi');
}

const kDeco = [
  [10, '🦋'],
  [30, '🐝'],
  [60, '🐦'],
  [100, '🌈'],
  [160, '🦚'],
];

// ---------- bahan soal ----------
final RegExp _marks = RegExp('[\u0610-\u061A\u064B-\u065F\u06D6-\u06ED\u0640]');
final RegExp _nonLetters = RegExp('[^\u0621-\u064A]');

/// Buang harakat dan samakan bentuk huruf, untuk membandingkan teks Arab.
String arStrip(String s) => s
    .replaceAll(_marks, '')
    .replaceAll(RegExp('[\u0671\u0622\u0623\u0625]'), '\u0627')
    .replaceAll('\u0629', '\u0647')
    .replaceAll('\u0649', '\u064A')
    .replaceAll('\u0624', '\u0648')
    .replaceAll('\u0626', '\u064A')
    .replaceAll(_nonLetters, '');

String trimAr(String t, [int n = 9]) {
  final w = t.split(RegExp(r'\s+'));
  return w.length > n ? '${w.sublist(0, n).join(' ')} …' : t;
}

String trimId(String t, [int n = 64]) {
  if (t.length <= n) return t;
  final cut = t.substring(0, n);
  final sp = cut.lastIndexOf(' ');
  return '${sp > 20 ? cut.substring(0, sp) : cut}…';
}

class PoolAyah {
  final Ayah a;
  final int w;
  const PoolAyah(this.a, this.w);
}

class Pool {
  final List<PoolAyah> list;
  final Map<String, PoolAyah> byId;
  final int own;
  final List<int> surahs;
  const Pool(this.list, this.byId, this.own, this.surahs);
}

Pool buildPool(Map<String, dynamic> p) {
  final list = <PoolAyah>[];
  final byId = <String, PoolAyah>{};
  final mem = memOf(p);
  final gm = gmissOf(p);
  void add(int s, int a, int b, List<dynamic>? weak) {
    for (final x in QuranData.surah(s).ayat.sublist(a - 1, b)) {
      final id = '${x.s}:${x.n}';
      if (byId.containsKey(id)) continue;
      final w = ((weak != null && weak.contains(x.n)) ? 3 : 1) + min<int>(2, _int(gm[id]));
      final pa = PoolAyah(x, w);
      byId[id] = pa;
      list.add(pa);
    }
  }

  for (final k in mem.keys) {
    final c = parseKey(k);
    final m = mem[k];
    add(c.s, c.a, c.b, m is Map && m['weak'] is List ? m['weak'] as List<dynamic> : null);
  }
  final own = list.length;
  if (own < 12) {
    for (var s = 114; s >= 105; s--) {
      add(s, 1, QuranData.surah(s).ayat.length, null);
    }
  }
  final surahs = <int>{for (final x in list) x.a.s}.toList();
  return Pool(list, byId, own, surahs);
}

List<T> shuffled<T>(Iterable<T> it) => it.toList()..shuffle(rng);

List<PoolAyah> wpick(List<PoolAyah> src, int n) {
  final a = [...src];
  final out = <PoolAyah>[];
  while (a.isNotEmpty && out.length < n) {
    final total = a.fold<int>(0, (x, y) => x + y.w);
    var t = rng.nextDouble() * total;
    var i = 0;
    while (i < a.length - 1) {
      t -= a[i].w;
      if (t <= 0) break;
      i++;
    }
    out.add(a.removeAt(i));
  }
  return out;
}

List<T> distinctBy<T>(String correctKey, Iterable<T> cands, int n, String Function(T) keyFn) {
  final seen = <String>{correctKey};
  final out = <T>[];
  for (final c in cands) {
    final k = keyFn(c);
    if (k.isEmpty || seen.contains(k)) continue;
    seen.add(k);
    out.add(c);
    if (out.length >= n) break;
  }
  return out;
}

class QOpt {
  final String text;
  final String? sub;
  final bool arabic;
  final bool ok;
  const QOpt(this.text, {this.sub, this.arabic = true, this.ok = false});
}

class Question {
  final String ask;
  final String clue;
  final bool clueArabic;
  final String? note;
  final List<QOpt> opts;
  final String? reveal;
  final bool revealArabic;
  final bool two;
  final Ayah ref;
  const Question({
    required this.ask,
    required this.clue,
    required this.opts,
    required this.ref,
    this.clueArabic = true,
    this.note,
    this.reveal,
    this.revealArabic = false,
    this.two = false,
  });
}

typedef QMaker = Question? Function(Pool pool, Ayah x, int nOpt);

List<Ayah> _sameFirst(Pool pool, Ayah x, List<Ayah> skip) => [
      ...shuffled(pool.list.where((y) => y.a.s == x.s && !skip.contains(y.a)).map((y) => y.a)),
      ...shuffled(pool.list.where((y) => y.a.s != x.s).map((y) => y.a)),
    ];

List<QOpt> _arOpts(Ayah right, List<Ayah> wrong) => shuffled([QOpt(trimAr(right.ar), ok: true), for (final y in wrong) QOpt(trimAr(y.ar))]);

Question? qSambung(Pool pool, Ayah x, int nOpt) {
  final nx = pool.byId['${x.s}:${x.n + 1}']?.a;
  if (nx == null) return null;
  final d = distinctBy<Ayah>(arStrip(nx.ar), _sameFirst(pool, x, [x, nx]).where((y) => arStrip(y.ar) != arStrip(x.ar)), nOpt - 1, (y) => arStrip(y.ar));
  if (d.length < 2) return null;
  return Question(ask: 'Ayat sesudah ini yang mana?', clue: x.ar, note: '${QuranData.surah(x.s).name} · ayat ${x.n}', opts: _arOpts(nx, d), ref: nx);
}

Question? qHilang(Pool pool, Ayah x, int nOpt) {
  final w = x.ar.split(RegExp(r'\s+'));
  final idx = [for (var i = 0; i < w.length; i++) if (arStrip(w[i]).length >= 3) i];
  if (w.length < 3 || idx.isEmpty) return null;
  final i = idx[rng.nextInt(idx.length)];
  final same = <String>[];
  for (final y in pool.list.where((y) => y.a.s == x.s)) {
    same.addAll(y.a.ar.split(RegExp(r'\s+')));
  }
  final other = <String>[];
  for (final y in shuffled(pool.list).take(20)) {
    other.addAll(y.a.ar.split(RegExp(r'\s+')));
  }
  final cands = [...shuffled(same), ...shuffled(other)].where((t) => arStrip(t).length >= 2);
  final d = distinctBy<String>(arStrip(w[i]), cands, 3, arStrip);
  if (d.length < 2) return null;
  final clue = [for (var j = 0; j < w.length; j++) j == i ? '( ؟ )' : w[j]].join(' ');
  return Question(
    ask: 'Kata mana yang hilang?',
    clue: clue,
    note: '${QuranData.surah(x.s).name} · ayat ${x.n}',
    opts: shuffled([QOpt(w[i], ok: true), for (final t in d) QOpt(t)]),
    reveal: x.ar,
    revealArabic: true,
    two: true,
    ref: x,
  );
}

Question? qTebak(Pool pool, Ayah x, int nOpt) {
  final key = arStrip(x.ar);
  bool has(int s) => QuranData.surah(s).ayat.any((y) => arStrip(y.ar) == key);
  final extra = [for (var s = 114; s >= 78; s--) if (!pool.surahs.contains(s)) s];
  final d = [...shuffled(pool.surahs.where((s) => s != x.s)), ...shuffled(extra).take(6)].where((s) => !has(s)).take(3).toList();
  if (d.length < 2) return null;
  QOpt o(int s, bool ok) => QOpt(QuranData.surah(s).name, sub: QuranData.surah(s).nameAr, arabic: false, ok: ok);
  return Question(
    ask: 'Ayat ini dari surah mana?',
    clue: x.ar,
    opts: shuffled([o(x.s, true), for (final s in d) o(s, false)]),
    reveal: '${QuranData.surah(x.s).name} · ayat ${x.n}',
    two: true,
    ref: x,
  );
}

Question? qArti(Pool pool, Ayah x, int nOpt) {
  final d = distinctBy<Ayah>(arStrip(x.ar), _sameFirst(pool, x, [x]), nOpt - 1, (y) => arStrip(y.ar));
  if (d.length < 2) return null;
  return Question(ask: 'Cari ayat yang artinya:', clue: '“${x.tr}”', clueArabic: false, opts: _arOpts(x, d), ref: x);
}

Question? qNomor(Pool pool, Ayah x, int nOpt) {
  final d = distinctBy<Ayah>(arStrip(x.ar), shuffled(pool.list.where((y) => y.a.s == x.s && y.a != x).map((y) => y.a)), nOpt - 1, (y) => arStrip(y.ar));
  if (d.length < 3) return null;
  return Question(ask: 'Cari ayatnya!', clue: 'Ayat ke-${x.n} surah ${QuranData.surah(x.s).name}', clueArabic: false, opts: _arOpts(x, d), ref: x);
}

List<Question> buildQs(Pool pool, List<QMaker> makers, int count, int nOpt) {
  final out = <Question>[];
  final used = <Ayah>{};
  Question? tryMake(QMaker make) {
    for (final x in wpick(pool.list.where((y) => !used.contains(y.a)).toList(), 40)) {
      final q = make(pool, x.a, nOpt);
      if (q != null) {
        used.add(x.a);
        return q;
      }
    }
    return null;
  }

  for (var i = 0; i < count; i++) {
    final make = makers[i % makers.length];
    final q = tryMake(make) ?? (identical(make, qArti) ? null : tryMake(qArti));
    if (q != null) out.add(q);
  }
  return out;
}

// ---------- susun ayat / susun arti ----------
/// Pecah kata menjadi segmen (maks [maxPer] kata), tiap segmen berisi keping berukuran [chunk] kata.
List<List<String>> segmentWords(List<String> words, int maxPer, int chunk) {
  final nseg = (words.length / maxPer).ceil();
  final size = (words.length / (nseg == 0 ? 1 : nseg)).ceil();
  final segs = <List<String>>[];
  for (var i = 0; i < words.length; i += size) {
    final w = words.sublist(i, min(words.length, i + size));
    final chunks = <String>[];
    if (chunk == 1) {
      chunks.addAll(w);
    } else {
      final nc = max(1, (w.length / chunk).round());
      final cs = (w.length / nc).ceil();
      for (var k = 0; k < w.length; k += cs) {
        chunks.add(w.sublist(k, min(w.length, k + cs)).join(' '));
      }
    }
    segs.add(chunks);
  }
  return segs;
}

// ---------- riwayat sesi & rekaman (untuk Mode Ibu) ----------
List<dynamic> recsOf(Map<String, dynamic> p) {
  if (p['recs'] is! List) p['recs'] = <dynamic>[];
  return p['recs'] as List<dynamic>;
}

/// Tambah riwayat sesi (terbaru di depan). Mengembalikan path rekaman lama yang boleh dihapus.
List<String> addRec(AppState app, Map<String, dynamic> p, {required String key, required String r, required String how, String? path}) {
  final recs = recsOf(p);
  recs.insert(0, <String, dynamic>{'id': 'r${DateTime.now().millisecondsSinceEpoch}', 'key': key, 't': DateTime.now().millisecondsSinceEpoch, 'r': r, 'how': how, 'path': path});
  final old = <String>[];
  while (recs.length > 40) {
    final x = recs.removeLast();
    if (x is Map && x['path'] is String) old.add(x['path'] as String);
  }
  app.save();
  return old;
}

/// Ibu mengoreksi hasil sebuah sesi: Lancar → Ragu → Lupa → Lancar.
String correctRec(AppState app, Map<String, dynamic> p, Map<String, dynamic> rec) {
  const order = ['l', 'r', 'x'];
  final next = order[(order.indexOf('${rec['r']}') + 1) % 3];
  rec['r'] = next;
  rec['edited'] = true;
  final key = '${rec['key']}';
  final newest = recsOf(p).firstWhere((x) => x is Map && x['key'] == key, orElse: () => null);
  final m = memOf(p)[key];
  if (identical(newest, rec) && m is Map<String, dynamic>) {
    if (m['last'] == 'l') m['box'] = max(0, _int(m['box']) - 1);
    m['n'] = max(0, _int(m['n']) - 1);
    final weak = m['weak'] is List ? (m['weak'] as List).whereType<int>().toList() : <int>[];
    applyResult(app, p, key, next, weak, noDay: true);
  } else {
    app.save();
  }
  return next;
}

class Stats {
  final StreakInfo si;
  final int bagian;
  final int ayat;
  final int mutqin;
  final int aktif;
  final int sesi;
  final int jatuhTempo;
  final int belumPernah;
  final List<String> weak;
  final List<String> lancar;
  const Stats(this.si, this.bagian, this.ayat, this.mutqin, this.aktif, this.sesi, this.jatuhTempo, this.belumPernah, this.weak, this.lancar);
}

Stats statsOf(Map<String, dynamic> p, String today) {
  final mem = memOf(p);
  final days = daysOf(p);
  var aktif = 0;
  var sesi = 0;
  for (var i = 0; i < 7; i++) {
    final n = _int(days[addDays(today, -i)]);
    if (n > 0) aktif++;
    sesi += n;
  }
  final keys = mem.keys.toList();
  String lastOf(String k) => '${(mem[k] as Map)['last']}';
  final weak = keys.where((k) => lastOf(k) == 'x' || lastOf(k) == 'r').toList()..sort((a, b) => (lastOf(a) == 'x' ? 0 : 1) - (lastOf(b) == 'x' ? 0 : 1));
  return Stats(
    streakInfo(p, today),
    keys.length,
    keys.fold<int>(0, (x, k) => x + parseKey(k).count),
    keys.where((k) => _int((mem[k] as Map)['pass']) > 0).length,
    aktif,
    sesi,
    dueList(p, today).length,
    keys.where((k) => (mem[k] as Map)['last'] == null).length,
    weak,
    keys.where((k) => lastOf(k) == 'l').toList(),
  );
}

const _bulan = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];
String tanggalPanjang(String ds) {
  final d = _noon(ds);
  return '${d.day} ${_bulan[d.month - 1]} ${d.year}';
}

String reportText(Map<String, dynamic> p, String today, {required bool weekly}) {
  final s = statsOf(p, today);
  final mem = memOf(p);
  final lines = <String>[
    '*Laporan murojaah ${p['name'] ?? ''}*',
    weekly ? '7 hari terakhir, sampai ${tanggalPanjang(today)}' : tanggalPanjang(today),
    '',
    '🔥 Istiqamah: ${s.si.n} hari (udzur minggu ini ${s.si.udz}/2)',
    '📅 Aktif ${s.aktif} dari 7 hari · ${s.sesi} sesi murojaah',
    '📖 Hafalan terdaftar: ${s.ayat} ayat (${s.bagian} bagian)',
    '🏅 Lolos uji mutqin: ${s.mutqin} bagian',
  ];
  String withWeak(String k) {
    final w = (mem[k] as Map)['weak'];
    return (w is List && w.isNotEmpty) ? '${secLabel(k)} (ayat ${w.join(', ')})' : secLabel(k);
  }

  if (weekly) {
    lines.add('');
    lines.add('✅ Lancar: ${s.lancar.isEmpty ? '-' : s.lancar.map(secLabel).join(', ')}');
    lines.add('⚠ Perlu disimak: ${s.weak.isEmpty ? '-' : s.weak.map(withWeak).join('; ')}');
    lines.add('');
    lines.add('Catatan: hasil berasal dari cek suara aplikasi atau penilaian anak dan orang tua. Mohon disimak langsung, Ustadzah.');
  } else if (s.weak.isNotEmpty) {
    lines.add('⚠ Perlu diulang: ${s.weak.map(secLabel).join(', ')}');
  }
  lines.add('');
  lines.add('_dikirim dari Susun Ayat_');
  return lines.join('\n');
}

// ---------- cek suara: cocokkan kata yang terdengar dengan ayat ----------
class ExpWord {
  final String raw;
  final int n; // nomor ayat
  final List<String> v; // ejaan yang diterima
  const ExpWord(this.raw, this.n, this.v);
}

/// Kata Utsmani punya beberapa ejaan: alif khanjariyah dibuang, atau dijadikan alif biasa.
List<String> arVariants(String w) {
  final base = w.replaceAll('\u0648\u0670', '\u0627').replaceAll('\u0649\u0670', '\u064A');
  final a = arStrip(w.replaceAll('\u0670', ''));
  final b = arStrip(base.replaceAll('\u0670', '\u0627'));
  final c = arStrip(w.replaceAll('\u0648\u0670', '\u0627').replaceAll('\u0670', ''));
  final out = <String>{a, b, c}.where((x) => x.isNotEmpty).toList();
  return out.isEmpty ? [arStrip(w)] : out;
}

List<ExpWord> expWords(Sec c) => [
      for (final x in ayatOf(c))
        for (final w in x.ar.split(RegExp(r'\s+')))
          if (w.isNotEmpty) ExpWord(w, x.n, arVariants(w)),
    ];

int _lev(String a, String b) {
  if (a == b) return 0;
  final m = a.length;
  final n = b.length;
  if (m == 0) return n;
  if (n == 0) return m;
  var prev = List<int>.generate(n + 1, (j) => j);
  for (var i = 1; i <= m; i++) {
    final cur = List<int>.filled(n + 1, 0);
    cur[0] = i;
    for (var j = 1; j <= n; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      cur[j] = min(min(prev[j] + 1, cur[j - 1] + 1), prev[j - 1] + cost);
    }
    prev = cur;
  }
  return prev[n];
}

double simStr(String a, String b) {
  if (a.isEmpty || b.isEmpty) return 0;
  return 1 - _lev(a, b) / max(a.length, b.length);
}

/// Pecah teks yang terdengar; gabungkan awalan satu huruf (و ف ب ل ك) ke kata berikutnya.
List<String> arTokens(String text) {
  final raw = text.split(RegExp(r'\s+')).map(arStrip).where((x) => x.isNotEmpty).toList();
  final out = <String>[];
  for (var i = 0; i < raw.length; i++) {
    if (raw[i].length == 1 && 'وفبلك'.contains(raw[i]) && i + 1 < raw.length) {
      out.add(raw[i] + raw[i + 1]);
      i++;
    } else {
      out.add(raw[i]);
    }
  }
  return out;
}

double _simBest(String heard, List<String> vars) => vars.fold<double>(0, (best, v) => max(best, simStr(heard, v)));
double _need(int len, int k) {
  final t = len <= 2 ? 0.99 : (len <= 4 ? 0.7 : 0.62);
  return k > 0 ? min(0.99, t + 0.13) : t;
}

class AlignResult {
  final List<int> st; // 0 belum, 1 benar, 2 dibantu, 3 terlewat
  final int p; // posisi kata berikutnya
  const AlignResult(this.st, this.p);
}

AlignResult alignWords(List<ExpWord> exp, List<String> heard, Set<int> hinted) {
  final st = List<int>.filled(exp.length, 0);
  var p = 0;
  void adv() {
    while (p < exp.length && hinted.contains(p)) {
      st[p] = 2;
      p++;
    }
  }

  adv();
  for (final hw in heard) {
    if (p >= exp.length) break;
    if (hw.isEmpty) continue;
    var hit = -1;
    for (var k = 0; k < 4 && p + k < exp.length; k++) {
      if (hinted.contains(p + k)) continue;
      final v = exp[p + k].v;
      if (_simBest(hw, v) >= _need(v[0].length, k)) {
        hit = k;
        break;
      }
    }
    if (hit < 0 && p + 1 < exp.length) {
      // pengenal suara menyambung dua kata
      if (simStr(hw, exp[p].v[0] + exp[p + 1].v[0]) >= 0.72) {
        st[p] = 1;
        st[p + 1] = 1;
        p += 2;
        adv();
        continue;
      }
    }
    if (hit < 0) continue;
    for (var k = 0; k < hit; k++) {
      if (st[p + k] == 0) st[p + k] = 3;
    }
    st[p + hit] = 1;
    p += hit + 1;
    adv();
  }
  return AlignResult(st, p);
}
