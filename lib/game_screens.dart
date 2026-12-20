import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core.dart';
import 'hafalan_screens.dart';
import 'logic.dart';
import 'screens.dart';

const _ar = TextStyle(fontFamily: 'AmiriQuran', fontSize: 24, height: 1.9, color: kInk);

String starStr(int n) => '★' * n + '☆' * (3 - n);

class GameInfo {
  final String key;
  final String emoji;
  final String name;
  final String desc;
  const GameInfo(this.key, this.emoji, this.name, this.desc);
}

const kGames = [
  GameInfo('sambung', '🔗', 'Sambung Ayat', 'Pilih ayat sesudahnya'),
  GameInfo('hilang', '🧐', 'Kata yang Hilang', 'Temukan kata yang kosong'),
  GameInfo('tebak', '🕵️', 'Tebak Surah', 'Ayat ini dari surah mana?'),
  GameInfo('memori', '🃏', 'Kartu Memori', 'Cocokkan ayat dengan artinya'),
  GameInfo('petualang', '🗺️', 'Petualangan Cari Ayat', 'Lewati 6 pos, temukan ayatnya, buka peti harta'),
];

/// Dialog menang: simpan bintang + air, tawarkan main lagi.
void showWin(BuildContext context, {required String progKey, required int stars, required int air, required String sub, required VoidCallback onAgain}) {
  final app = AppScope.of(context);
  final sticker = reward(app, app.me!, progKey, stars, air);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      title: Column(children: [
        Text(starStr(stars), style: const TextStyle(color: kGold, fontSize: 44, letterSpacing: 4)),
        Text(stars == 3 ? 'MasyaAllah! Sempurna!' : (stars == 2 ? 'Hebat sekali!' : 'Alhamdulillah, selesai!'), textAlign: TextAlign.center),
      ]),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54)),
        const SizedBox(height: 8),
        Text('+$air 💧 air untuk Kebun Hafalan', style: const TextStyle(color: kGreenDark, fontWeight: FontWeight.w800)),
        if (sticker.isNotEmpty) ...[const SizedBox(height: 8), Text(sticker, style: const TextStyle(fontSize: 52)), const Text('Kartu hadiah baru! 🎁', style: TextStyle(fontWeight: FontWeight.w800))],
      ]),
      actionsAlignment: MainAxisAlignment.center,
      actionsOverflowAlignment: OverflowBarAlignment.center,
      actions: [
        FilledButton(
          onPressed: () {
            Navigator.pop(ctx);
            onAgain();
          },
          child: const Text('🔁 Main lagi'),
        ),
        FilledButton.tonal(
          onPressed: () {
            Navigator.pop(ctx);
            Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => const KebunScreen()));
          },
          child: const Text('🌳 Lihat kebun'),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            Navigator.pop(context);
          },
          child: const Text('Game lain'),
        ),
      ],
    ),
  );
}

Widget _notEnough(BuildContext context, String title) => Scaffold(
      appBar: AppBar(title: Text(title)),
      body: const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Hafalan terdaftar belum cukup untuk game ini.', textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 16)))),
    );

// ---------- hub ----------
class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.me!;
    final pool = buildPool(p);
    final prog = progOf(p);
    int st(String k) => (prog['G:$k:${app.today}'] as num?)?.toInt() ?? 0;

    Widget card(String e, String name, String desc, VoidCallback onTap, {int? stars}) => SoftCard(
          onTap: onTap,
          child: Row(children: [
            SizedBox(width: 50, child: Text(e, textAlign: TextAlign.center, style: const TextStyle(fontSize: 34))),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(desc, style: const TextStyle(color: Colors.black54, fontSize: 13)),
              ]),
            ),
            if (stars != null) Text(starStr(stars), style: const TextStyle(color: kGold, fontSize: 16)),
          ]),
        );

    void open(String k) {
      if (k == 'memori') {
        pushScreen(context, const MemoriScreen());
      } else if (k == 'petualang') {
        pushScreen(context, const AdventureScreen());
      } else {
        pushScreen(context, QuizScreen(game: k));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('🎮 Main & Murojaah'), actions: [Center(child: Padding(padding: const EdgeInsets.only(right: 16), child: Text('💧 ${airOf(p)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))))]),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            color: kSoft,
            child: Text(
              pool.own >= 12
                  ? 'Soal diambil dari hafalanmu (${pool.own} ayat). Ayat yang masih ragu lebih sering muncul.'
                  : 'Hafalanmu belum banyak terdaftar, jadi soal memakai surat-surat pendek Juz 30. Isi Hafalanku supaya soalnya sesuai hafalanmu.',
              style: const TextStyle(color: kGreenDark, height: 1.4),
            ),
          ),
          for (final g in kGames) card(g.emoji, g.name, g.desc, () => open(g.key), stars: st(g.key)),
          card('🧩', 'Susun Ayat', 'Susun kata Arab sampai ayatnya lengkap', () => pushScreen(context, const SusunPickerScreen(mode: 'S'))),
          card('💡', 'Susun Arti', 'Susun arti ayat di bawah ayatnya', () => pushScreen(context, const SusunPickerScreen(mode: 'A'))),
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('Bintang game: paling banyak 3 per game per hari. Istiqamah tetap dihitung dari murojaah, bukan dari game.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black45, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}

// ---------- kuis pilihan: sambung ayat, kata yang hilang, tebak surah ----------
class QuizScreen extends StatefulWidget {
  final String game;
  const QuizScreen({super.key, required this.game});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<Question> _qs = [];
  int _i = 0;
  int _wrong = 0;
  int _right = 0;
  bool _miss = false;
  bool _lock = false;
  bool _started = false;
  final Set<int> _bad = {};
  int? _good;

  GameInfo get _info => kGames.firstWhere((g) => g.key == widget.game);

  void _start() {
    final app = AppScope.of(context);
    const makers = <String, QMaker>{'sambung': qSambung, 'hilang': qHilang, 'tebak': qTebak};
    _qs = buildQs(buildPool(app.me!), [makers[widget.game]!], 8, 4);
    _i = 0;
    _wrong = 0;
    _right = 0;
    _miss = false;
    _lock = false;
    _bad.clear();
    _good = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start();
    }
  }

  void _tap(int k) {
    if (_lock || _bad.contains(k)) return;
    final q = _qs[_i];
    final app = AppScope.of(context);
    if (q.opts[k].ok) {
      if (!_miss) _right++;
      setState(() {
        _lock = true;
        _good = k;
      });
      Future<void>.delayed(Duration(milliseconds: q.reveal != null ? 1300 : 750), () {
        if (!mounted) return;
        if (_i + 1 >= _qs.length) {
          final stars = _wrong == 0 ? 3 : (_wrong <= 2 ? 2 : 1);
          showWin(context, progKey: 'G:${widget.game}:${app.today}', stars: stars, air: _right, sub: '${_info.name} · benar langsung $_right dari ${_qs.length}', onAgain: () => setState(_start));
        } else {
          setState(() {
            _i++;
            _miss = false;
            _lock = false;
            _bad.clear();
            _good = null;
          });
        }
      });
    } else {
      HapticFeedback.mediumImpact();
      if (!_miss) noteMiss(app, app.me!, q.ref);
      setState(() {
        _wrong++;
        _miss = true;
        _bad.add(k);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_qs.length < 3) return _notEnough(context, '${_info.emoji} ${_info.name}');
    final q = _qs[_i];
    Widget opt(int k) {
      final o = q.opts[k];
      final bad = _bad.contains(k);
      final good = _good == k;
      return Opacity(
        opacity: bad ? 0.4 : 1,
        child: Material(
          color: good ? const Color(0xFFD9F2EA) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => _tap(k),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: bad ? Colors.black26 : kGreen, width: 2)),
              child: o.arabic
                  ? Text(o.text, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _ar.copyWith(color: kGreenDark))
                  : Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(o.text, style: const TextStyle(color: kGreenDark, fontSize: 16, fontWeight: FontWeight.w800)),
                      if (o.sub != null) Text(o.sub!, style: _ar.copyWith(fontSize: 20, color: kGreenDark)),
                    ]),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('${_info.emoji} ${_info.name}'),
        actions: [Center(child: Padding(padding: const EdgeInsets.only(right: 16), child: Text('${_i + 1}/${_qs.length}   ❌ $_wrong', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))))],
      ),
      body: Column(children: [
        LinearProgressIndicator(value: _i / _qs.length, color: kGold, backgroundColor: kGreenDark, minHeight: 8),
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text(q.ask, textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            SoftCard(
              child: Column(children: [
                q.clueArabic
                    ? Text(q.clue, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 28))
                    : Text(q.clue, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.5)),
                if (q.note != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(q.note!, style: const TextStyle(color: Colors.black45, fontSize: 13))),
              ]),
            ),
            if (_good != null && q.reveal != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: q.revealArabic
                    ? Text(q.reveal!, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _ar.copyWith(color: kGreenDark))
                    : Text(q.reveal!, textAlign: TextAlign.center, style: const TextStyle(color: kGreenDark, fontWeight: FontWeight.w800)),
              ),
          ]),
        ),
        Container(
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE8D9A8), width: 3))),
          padding: const EdgeInsets.all(10),
          child: SafeArea(
            top: false,
            child: q.two
                ? GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 2.1,
                    children: [for (var k = 0; k < q.opts.length; k++) opt(k)],
                  )
                : ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.55),
                    child: ListView(shrinkWrap: true, children: [for (var k = 0; k < q.opts.length; k++) Padding(padding: const EdgeInsets.only(bottom: 10), child: opt(k))]),
                  ),
          ),
        ),
      ]),
    );
  }
}

// ---------- kartu memori ----------
class _MCard {
  final int pid;
  final bool arabic;
  final String text;
  final Ayah ayah;
  bool open = false;
  bool done = false;
  _MCard(this.pid, this.arabic, this.text, this.ayah);
}

class MemoriScreen extends StatefulWidget {
  const MemoriScreen({super.key});

  @override
  State<MemoriScreen> createState() => _MemoriScreenState();
}

class _MemoriScreenState extends State<MemoriScreen> {
  List<_MCard> _cards = [];
  final List<_MCard> _sel = [];
  int _tries = 0;
  int _found = 0;
  int _pairs = 0;
  bool _lock = false;
  bool _started = false;

  void _start() {
    final pool = buildPool(AppScope.of(context).me!);
    final short = pool.list.where((x) => x.a.ar.split(RegExp(r'\s+')).length <= 7).toList();
    final picked = <Ayah>[];
    final seenA = <String>{};
    final seenT = <String>{};
    for (final x in wpick(short.length >= 6 ? short : pool.list, 60)) {
      final a = arStrip(x.a.ar);
      final t = trimId(x.a.tr);
      if (seenA.contains(a) || seenT.contains(t)) continue;
      seenA.add(a);
      seenT.add(t);
      picked.add(x.a);
      if (picked.length >= 6) break;
    }
    final cards = <_MCard>[];
    for (var i = 0; i < picked.length; i++) {
      cards.add(_MCard(i, true, trimAr(picked[i].ar, 7), picked[i]));
      cards.add(_MCard(i, false, trimId(picked[i].tr), picked[i]));
    }
    cards.shuffle(rng);
    _cards = cards;
    _sel.clear();
    _tries = 0;
    _found = 0;
    _pairs = picked.length;
    _lock = false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start();
    }
  }

  void _tap(_MCard c) {
    if (_lock || c.done || c.open) return;
    final app = AppScope.of(context);
    setState(() {
      c.open = true;
      _sel.add(c);
    });
    if (_sel.length < 2) return;
    _tries++;
    final a = _sel[0];
    final b = _sel[1];
    _sel.clear();
    if (a.pid == b.pid && a.arabic != b.arabic) {
      setState(() {
        a.done = true;
        b.done = true;
        a.open = false;
        b.open = false;
        _found++;
      });
      if (_found >= _pairs) {
        final stars = _tries <= _pairs + 2 ? 3 : (_tries <= _pairs * 2 ? 2 : 1);
        Future<void>.delayed(const Duration(milliseconds: 400), () {
          if (!mounted) return;
          showWin(context, progKey: 'G:memori:${app.today}', stars: stars, air: _pairs, sub: 'Kartu Memori · $_pairs pasang dalam $_tries kali coba', onAgain: () => setState(_start));
        });
      }
    } else {
      HapticFeedback.mediumImpact();
      noteMiss(app, app.me!, a.ayah);
      setState(() => _lock = true);
      Future<void>.delayed(const Duration(milliseconds: 1100), () {
        if (!mounted) return;
        setState(() {
          a.open = false;
          b.open = false;
          _lock = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_pairs < 4) return _notEnough(context, '🃏 Kartu Memori');
    return Scaffold(
      appBar: AppBar(
        title: const Text('🃏 Kartu Memori'),
        actions: [Center(child: Padding(padding: const EdgeInsets.only(right: 16), child: Text('Coba: $_tries   $_found/$_pairs', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))))],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Balik dua kartu: cocokkan ayat dengan artinya.', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 0.75,
          children: [
            for (final c in _cards)
              Material(
                color: c.done ? const Color(0xFFD9F2EA) : (c.open ? Colors.white : kGreen),
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _tap(c),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: c.open ? kGold : (c.done ? kGreen : Colors.transparent), width: 2)),
                    child: (c.done || c.open)
                        ? (c.arabic
                            ? Text(c.text, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 18, height: 1.7, color: c.done ? kGreenDark : kInk))
                            : Text(c.text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, height: 1.3, color: Colors.black87)))
                        : const Text('🌙', style: TextStyle(fontSize: 28)),
                  ),
                ),
              ),
          ],
        ),
      ]),
    );
  }
}

// ---------- petualangan cari ayat ----------
const _pos = [
  ['🏜️', 'Gurun Pasir'],
  ['🌴', 'Oasis'],
  ['⛰️', 'Bukit Batu'],
  ['🏞️', 'Sungai'],
  ['🌙', 'Gua Cahaya'],
  ['🕌', 'Gerbang Kota'],
];

class AdventureScreen extends StatefulWidget {
  const AdventureScreen({super.key});

  @override
  State<AdventureScreen> createState() => _AdventureScreenState();
}

class _AdventureScreenState extends State<AdventureScreen> {
  List<Question> _qs = [];
  int _at = 0;
  int _hearts = 3;
  int _wrong = 0;
  int _right = 0;
  bool _cari = false;
  bool _miss = false;
  bool _lock = false;
  bool _started = false;
  final Set<int> _bad = {};
  int? _good;

  void _start() {
    final pool = buildPool(AppScope.of(context).me!);
    _qs = buildQs(pool, [qArti, qSambung, qNomor, qArti, qSambung, qArti], 6, 6);
    _at = 0;
    _hearts = 3;
    _wrong = 0;
    _right = 0;
    _cari = false;
    _miss = false;
    _lock = false;
    _bad.clear();
    _good = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start();
    }
  }

  String get _heartStr => '❤️' * _hearts + '🤍' * (3 - _hearts);

  void _tap(int k) {
    if (_lock || _bad.contains(k)) return;
    final q = _qs[_at];
    final app = AppScope.of(context);
    if (q.opts[k].ok) {
      if (!_miss) _right++;
      setState(() {
        _lock = true;
        _good = k;
      });
      toast(context, '🗝️ Ketemu! Kunci didapat');
      Future<void>.delayed(const Duration(milliseconds: 1000), () {
        if (!mounted) return;
        setState(() {
          _at++;
          _cari = false;
          _lock = false;
          _miss = false;
          _bad.clear();
          _good = null;
        });
        if (_at >= _qs.length) {
          final p = app.me!;
          p['adv'] = ((p['adv'] as num?)?.toInt() ?? 0) + 1;
          final stars = _wrong == 0 ? 3 : (_wrong <= 3 ? 2 : 1);
          showWin(context, progKey: 'G:petualang:${app.today}', stars: stars, air: _right + 2, sub: 'Petualangan · ${_qs.length} pos, salah $_wrong kali', onAgain: () => setState(_start));
        }
      });
    } else {
      HapticFeedback.mediumImpact();
      if (!_miss) noteMiss(app, app.me!, q.ref);
      setState(() {
        _wrong++;
        _miss = true;
        _bad.add(k);
        _hearts--;
        if (_hearts <= 0) _hearts = 3;
      });
      if (_hearts == 3) toast(context, 'Tenaga habis… minum dulu 💧 Tenaga penuh lagi, ayo coba!');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_qs.length < 4) return _notEnough(context, '🗺️ Petualangan Cari Ayat');
    final app = AppScope.of(context);
    final n = _qs.length;
    final hearts = Center(child: Padding(padding: const EdgeInsets.only(right: 16), child: Text(_heartStr, style: const TextStyle(fontSize: 16))));

    if (_at >= n) {
      return Scaffold(
        appBar: AppBar(title: const Text('🗺️ Petualangan Cari Ayat')),
        body: const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [Text('🎁', style: TextStyle(fontSize: 100)), Text('Peti harta terbuka!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800))])),
      );
    }

    if (!_cari) {
      Widget node(int i, String emoji, String title, String sub, {bool done = false, bool cur = false}) {
        final dot = Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 70,
            height: 70,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: cur ? kHighlight : (done ? const Color(0xFFD9F2EA) : Colors.white), shape: BoxShape.circle, border: Border.all(color: cur ? kGold : kLine, width: cur ? 4 : 2)),
            child: Opacity(opacity: done || cur ? 1 : 0.4, child: Text(emoji, style: const TextStyle(fontSize: 32))),
          ),
          if (cur) Positioned(right: -10, top: -18, child: ProfileBubble(app.me!)),
        ]);
        final label = Expanded(
          child: Column(crossAxisAlignment: i.isEven ? CrossAxisAlignment.start : CrossAxisAlignment.end, children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(sub, style: const TextStyle(color: Colors.black54, fontSize: 13)),
          ]),
        );
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(children: i.isEven ? [dot, const SizedBox(width: 12), label] : [label, const SizedBox(width: 12), dot]),
        );
      }

      return Scaffold(
        appBar: AppBar(title: const Text('🗺️ Petualangan Cari Ayat'), actions: [hearts]),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text('Di tiap pos ada satu ayat yang harus kamu temukan. 🗝️ $_at/$n', textAlign: TextAlign.center, style: const TextStyle(color: kMuted)),
          const SizedBox(height: 14),
          for (var i = 0; i < n; i++)
            node(i, _pos[i][0], 'Pos ${i + 1} · ${_pos[i][1]}', i < _at ? '🗝️ Kunci didapat' : (i == _at ? 'Kamu di sini' : 'Belum terbuka'), done: i < _at, cur: i == _at),
          node(n, '🎁', 'Peti Harta', 'Kumpulkan $n kunci'),
          FilledButton(onPressed: () => setState(() => _cari = true), child: Text('Jelajahi ${_pos[_at][1]} ▶')),
        ]),
      );
    }

    final q = _qs[_at];
    final ask = q.ask.contains('sesudah') ? 'Cari ayat sesudah ini:' : q.ask;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => setState(() => _cari = false)),
        title: Text('${_pos[_at][0]} ${_pos[_at][1]}'),
        actions: [hearts],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFF6DC), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE8D9A8), width: 2)),
          child: Column(children: [
            Text('📜 $ask', style: const TextStyle(color: kMuted, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            q.clueArabic
                ? Text(q.clue, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 26))
                : Text(q.clue, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.5)),
          ]),
        ),
        const SizedBox(height: 12),
        const Text('Ketuk ayat yang kamu cari 👇', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.35,
          children: [
            for (var k = 0; k < q.opts.length; k++)
              Opacity(
                opacity: _bad.contains(k) ? 0.35 : 1,
                child: Transform.rotate(
                  angle: (k % 3 - 1) * 0.02,
                  child: Material(
                    color: _good == k ? kHighlight : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () => _tap(k),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _good == k ? kGold : const Color(0xFFE8D9A8), width: 2)),
                        child: Text(q.opts[k].text, textAlign: TextAlign.center, textDirection: TextDirection.rtl, maxLines: 3, overflow: TextOverflow.ellipsis, style: _ar.copyWith(fontSize: 20, height: 1.7)),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ]),
    );
  }
}

class ProfileBubble extends StatelessWidget {
  final Map<String, dynamic> p;
  const ProfileBubble(this.p, {super.key});

  @override
  Widget build(BuildContext context) => ProfileAvatar(p, size: 34);
}

// ---------- susun ayat / susun arti ----------
class SusunPickerScreen extends StatefulWidget {
  final String mode; // 'S' susun ayat, 'A' susun arti
  const SusunPickerScreen({super.key, required this.mode});

  @override
  State<SusunPickerScreen> createState() => _SusunPickerScreenState();
}

class _SusunPickerScreenState extends State<SusunPickerScreen> {
  int _juz = 30;
  int _lvl = 1;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final prog = progOf(app.me!);
    final secs = [for (final r in QuranData.juzRanges(_juz)) ...sections(r.s, r.a, r.b)];
    return Scaffold(
      appBar: AppBar(title: Text(widget.mode == 'S' ? '🧩 Susun Ayat' : '💡 Susun Arti')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          child: Row(children: [
            Expanded(child: ChoiceChip(label: const Center(child: Text('🌱 Level 1 · ada bayangan')), selected: _lvl == 1, onSelected: (_) => setState(() => _lvl = 1))),
            const SizedBox(width: 8),
            Expanded(child: ChoiceChip(label: const Center(child: Text('🔥 Level 2 · tanpa bantuan')), selected: _lvl == 2, onSelected: (_) => setState(() => _lvl = 2))),
          ]),
        ),
        SizedBox(
          height: 56,
          child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), children: [
            for (var j = 30; j >= 1; j--)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(app.lockedJuz(j) ? 'Juz $j 🔒' : 'Juz $j'),
                  selected: j == _juz,
                  onSelected: (_) {
                    if (app.lockedJuz(j)) {
                      showLockDialog(context, 'Juz ini ada di Premium');
                    } else {
                      setState(() => _juz = j);
                    }
                  },
                ),
              ),
          ]),
        ),
        Expanded(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            for (final c in secs)
              SoftCard(
                onTap: () => pushScreen(context, SusunScreen(sec: c, mode: widget.mode, lvl: _lvl)),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(secLabel(c.key), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                      Text('${c.count} ayat', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                    ]),
                  ),
                  Text(starStr((prog['${widget.mode}$_lvl:${c.key}'] as num?)?.toInt() ?? 0), style: const TextStyle(color: kGold, fontSize: 16)),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _Tile {
  final String text;
  final int id;
  const _Tile(this.text, this.id);
}

class SusunScreen extends StatefulWidget {
  final Sec sec;
  final String mode;
  final int lvl;
  const SusunScreen({super.key, required this.sec, required this.mode, required this.lvl});

  @override
  State<SusunScreen> createState() => _SusunScreenState();
}

class _SusunScreenState extends State<SusunScreen> {
  late List<Ayah> _ayat;
  late List<List<List<String>>> _segs; // per ayat → segmen → keping
  int _ai = 0;
  int _si = 0;
  int _posN = 0;
  List<_Tile> _bank = [];
  int _wrong = 0;
  int _streak = 0;
  int _placed = 0;
  int _total = 0;
  int? _badId;
  final GlobalKey _curKey = GlobalKey();

  bool get _isS => widget.mode == 'S';

  @override
  void initState() {
    super.initState();
    _reset();
  }

  void _reset() {
    _ayat = ayatOf(widget.sec);
    _segs = [for (final x in _ayat) _isS ? segmentWords(x.ar.split(RegExp(r'\s+')), 8, 1) : segmentWords(x.tr.split(RegExp(r'\s+')), 18, 3)];
    _total = _segs.fold<int>(0, (a, s) => a + s.fold<int>(0, (b, c) => b + c.length));
    _ai = 0;
    _si = 0;
    _wrong = 0;
    _placed = 0;
    _deal();
  }

  void _deal() {
    final seg = _segs[_ai][_si];
    var bank = [for (var i = 0; i < seg.length; i++) _Tile(seg[i], i)]..shuffle(rng);
    if (seg.length > 1 && [for (var i = 0; i < bank.length; i++) bank[i].id == i].every((x) => x)) bank = bank.reversed.toList();
    _bank = bank;
    _posN = 0;
    _streak = 0;
    _badId = null;
  }

  void _scrollToCurrent() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _curKey.currentContext;
      if (c != null) Scrollable.ensureVisible(c, alignment: 0.3, duration: const Duration(milliseconds: 250));
    });
  }

  void _tap(_Tile t) {
    final seg = _segs[_ai][_si];
    if (t.text == seg[_posN]) {
      setState(() {
        _bank.remove(t);
        _posN++;
        _placed++;
        _streak = 0;
        _badId = null;
        if (_posN >= seg.length) {
          _si++;
          if (_si >= _segs[_ai].length) {
            _si = 0;
            _ai++;
          }
          if (_ai < _ayat.length) _deal();
        }
      });
      if (_ai >= _ayat.length) {
        final ratio = _wrong / _total;
        final stars = ratio == 0 ? 3 : (ratio <= 0.2 ? 2 : 1);
        showWin(context, progKey: '${widget.mode}${widget.lvl}:${widget.sec.key}', stars: stars, air: 3, sub: '${secLabel(widget.sec.key)} · salah $_wrong kali', onAgain: () => setState(_reset));
      } else {
        _scrollToCurrent();
      }
    } else {
      HapticFeedback.mediumImpact();
      setState(() {
        _wrong++;
        _streak++;
        _badId = t.id;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _ai >= _ayat.length;
    final lvl1 = widget.lvl == 1;
    const faint = Color(0x2E0E7C66);

    Widget ayahView(int i) {
      final x = _ayat[i];
      final mark = ' ۝${arDigits(x.n)}';
      if (done || i < _ai) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${x.ar}$mark', textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 26)),
          if (!_isS) Text(x.tr, style: const TextStyle(color: Color(0xFF5A5A5A), fontSize: 15, height: 1.5)),
        ]);
      }
      if (i > _ai) {
        if (!_isS) {
          return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${x.ar}$mark', textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 26)),
            const Text('• • •', style: TextStyle(color: kHidden)),
          ]);
        }
        return Text(lvl1 ? '${x.ar}$mark' : '• • •$mark', textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 26, color: lvl1 ? faint : kHidden));
      }
      // ayat yang sedang disusun
      final segs = _segs[i];
      final seg = segs[_si];
      final placed = [for (var k = 0; k < _si; k++) segs[k].join(' '), ...seg.sublist(0, _posN)].join(' ');
      final restSeg = seg.sublist(_posN).join(' ');
      final restAll = [for (var k = _si + 1; k < segs.length; k++) segs[k].join(' ')].join(' ');
      final spans = <InlineSpan>[
        TextSpan(text: placed, style: const TextStyle(color: kGreenDark)),
        if (restSeg.isNotEmpty) TextSpan(text: lvl1 ? ' $restSeg' : ' ${'▢ ' * (seg.length - _posN)}', style: TextStyle(color: lvl1 ? const Color(0x590E7C66) : kHidden)),
        if (restAll.isNotEmpty) TextSpan(text: lvl1 ? ' $restAll' : ' …', style: TextStyle(color: lvl1 ? faint : kHidden)),
      ];
      return Container(
        key: _curKey,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: kHighlight, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFFFD666), width: 2)),
        child: _isS
            ? Text.rich(TextSpan(children: spans), textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 26))
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('${x.ar}$mark', textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 26)),
                Text.rich(TextSpan(children: spans), style: const TextStyle(fontSize: 16, height: 1.6)),
              ]),
      );
    }

    final need = done ? null : _segs[_ai][_si][_posN];
    return Scaffold(
      appBar: AppBar(
        title: Text(secLabel(widget.sec.key)),
        actions: [Center(child: Padding(padding: const EdgeInsets.only(right: 16), child: Text('❌ $_wrong', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))))],
      ),
      body: Column(children: [
        LinearProgressIndicator(value: _total == 0 ? 0 : _placed / _total, color: kGold, backgroundColor: kGreenDark, minHeight: 8),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (widget.sec.a == 1 && widget.sec.s != 1 && widget.sec.s != 9) Text(kBismillah, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 26, color: kGreenDark)),
              for (var i = 0; i < _ayat.length; i++) Padding(padding: const EdgeInsets.only(bottom: 12), child: ayahView(i)),
            ]),
          ),
        ),
        if (!done)
          Container(
            width: double.infinity,
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.42),
            decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE8D9A8), width: 3))),
            padding: const EdgeInsets.all(10),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                child: Column(children: [
                  Text(_isS ? 'Ketuk kata sesuai urutan ayat 👆' : 'Ketuk arti sesuai urutan 👆', style: const TextStyle(color: kMuted, fontSize: 13)),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    textDirection: _isS ? TextDirection.rtl : TextDirection.ltr,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final t in _bank)
                        Material(
                          color: (_streak >= 3 && t.text == need) ? kHighlight : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => _tap(t),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: _badId == t.id ? const Color(0xFFE5484D) : kGreen, width: 2)),
                              child: _isS
                                  ? Text(t.text, textDirection: TextDirection.rtl, style: _ar.copyWith(fontSize: 26, height: 1.6, color: kGreenDark))
                                  : Text(t.text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: kGreenDark)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}
