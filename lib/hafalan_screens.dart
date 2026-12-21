import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'core.dart';
import 'logic.dart';
import 'quran_screens.dart';
import 'screens.dart';

const _arStyle = TextStyle(fontFamily: 'AmiriQuran', fontSize: 26, height: 2.0, color: kInk);

Future<T?> pushScreen<T>(BuildContext context, Widget w) => Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => w));

Widget resultChip(dynamic last) {
  const labels = {'l': 'Lancar', 'r': 'Ragu', 'x': 'Lupa'};
  const bg = {'l': Color(0xFFD9F2EA), 'r': Color(0xFFFFF0C2), 'x': Color(0xFFFFE0E0)};
  const fg = {'l': Color(0xFF0A5C4C), 'r': Color(0xFF8A5A00), 'x': Color(0xFFB4232A)};
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(color: bg[last] ?? const Color(0xFFEEEEEE), borderRadius: BorderRadius.circular(999)),
    child: Text(labels[last] ?? 'Belum', style: TextStyle(color: fg[last] ?? Colors.black54, fontWeight: FontWeight.w800, fontSize: 12)),
  );
}

// ---------- beranda ----------
class BerandaScreen extends StatelessWidget {
  final void Function(int) onOpenTab;
  const BerandaScreen({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.me!;
    final today = app.today;
    final mem = memOf(p);
    final si = streakInfo(p, today);
    final due = dueList(p, today);
    final mission = missionFor(p, today);
    final haus = due.where((k) => (mem[k] as Map)['last'] != null).length;
    final days = daysOf(p);
    final last = app.lastRead;
    if (si.n > ((p['best'] as num?)?.toInt() ?? 0)) p['best'] = si.n;
    const letters = ['S', 'S', 'R', 'K', 'J', 'S', 'M']; // Senin..Minggu

    Widget hero;
    if (mem.isEmpty) {
      hero = _Hero(title: '👋 Ayo mulai!', text: 'Pilih surat yang sudah kamu hafal dulu, nanti setiap hari ada misi murojaah.', chips: const ['Pilih hafalanku ▶'], onTap: () => pushScreen(context, const HafalankuScreen()));
    } else if (mission.isNotEmpty) {
      hero = _Hero(
        title: '🎯 Misi Murojaah Hari Ini',
        text: mission.map(secLabel).join(' · '),
        chips: ['${mission.length} bagian', if (due.length > mission.length) '+${due.length - mission.length} antre besok'],
        onTap: () => pushScreen(context, MurojaahScreen(queue: mission)),
      );
    } else {
      hero = const _Hero(title: '✅ Misi hari ini selesai!', text: 'MasyaAllah. Sambil menunggu, main game atau lihat kebunmu.', chips: []);
    }

    Widget tile(String e, String title, String sub, VoidCallback onTap, {String? badge}) => Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Row(children: [
                  Text(e, style: const TextStyle(fontSize: 32)),
                  const Spacer(),
                  if (badge != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFFE5484D), borderRadius: BorderRadius.circular(999)),
                      child: Text(badge, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                ]),
                const SizedBox(height: 4),
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black54, fontSize: 13)),
              ]),
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(
        title: Row(children: [ProfileAvatar(p, size: 32), const SizedBox(width: 10), Expanded(child: Text('${p['name'] ?? ''}', overflow: TextOverflow.ellipsis))]),
        actions: [
          TextButton(
            onPressed: () => pushScreen(context, const LencanaScreen()),
            child: Text('⭐ ${totalStars(p)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          hero,
          const SizedBox(height: 12),
          SoftCard(
            child: Row(children: [
              const Text('🔥', style: TextStyle(fontSize: 34)),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${si.n} hari', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const Text('istiqamah', style: TextStyle(color: Colors.black54, fontSize: 13)),
              ]),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 6; i >= 0; i--)
                    Builder(builder: (_) {
                      final d = addDays(today, -i);
                      final on = ((days[d] as num?)?.toInt() ?? 0) > 0;
                      return Container(
                        width: 22,
                        height: 22,
                        margin: const EdgeInsets.only(left: 4),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: on ? kGold : const Color(0xFFEEEEEE), borderRadius: BorderRadius.circular(7)),
                        child: Text(letters[DateTime.parse('${d}T12:00:00').weekday - 1], style: TextStyle(fontSize: 11, color: on ? const Color(0xFF4A3600) : Colors.black38)),
                      );
                    }),
                ]),
                const SizedBox(height: 4),
                Text('hari udzur terpakai ${si.udz}/2', style: const TextStyle(color: Colors.black54, fontSize: 12)),
              ]),
            ]),
          ),
          if (last != null)
            SoftCard(
              color: kGreen,
              onTap: () => openReader(context, 's', (last['s'] as num).toInt(), at: (last['n'] as num).toInt()),
              child: Row(children: [
                const Text('📖', style: TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Lanjutkan membaca', style: TextStyle(color: Color(0xFFD6F0E8), fontSize: 13)),
                    Text('${QuranData.surah((last['s'] as num).toInt()).name} · ayat ${last['n']}', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                  ]),
                ),
                const Icon(Icons.play_arrow, color: Colors.white),
              ]),
            ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.25,
            children: [
              tile('🎤', 'Murojaah', 'Baca tanpa lihat, lalu nilai', () => pushScreen(context, const PickMurojaahScreen())),
              tile('🌳', 'Kebun Hafalan', mem.isEmpty ? 'Belum ada tanaman' : '${mem.length} tanaman · 💧 ${airOf(p)}', () => pushScreen(context, const KebunScreen()), badge: haus > 0 ? '$haus haus' : null),
              tile('🏅', 'Lencana', 'Istiqamah & mutqin', () => pushScreen(context, const LencanaScreen())),
              tile('📚', 'Hafalanku', mem.isEmpty ? 'Belum diisi' : '${mem.length} bagian terdaftar', () => pushScreen(context, const HafalankuScreen())),
            ],
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final String title;
  final String text;
  final List<String> chips;
  final VoidCallback? onTap;
  const _Hero({required this.title, required this.text, required this.chips, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFC52E),
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: const TextStyle(color: Color(0xFF4A3600), fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(text, style: const TextStyle(color: Color(0xFF4A3600), fontSize: 15, height: 1.35)),
            if (chips.isNotEmpty) const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final c in chips)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(color: const Color(0x8CFFFFFF), borderRadius: BorderRadius.circular(999)),
                  child: Text(c, style: const TextStyle(color: Color(0xFF4A3600), fontWeight: FontWeight.w800, fontSize: 13)),
                ),
            ]),
          ]),
        ),
      ),
    );
  }
}

// ---------- hafalanku ----------
class HafalankuScreen extends StatefulWidget {
  const HafalankuScreen({super.key});

  @override
  State<HafalankuScreen> createState() => _HafalankuScreenState();
}

class _HafalankuScreenState extends State<HafalankuScreen> {
  int _juz = 30;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.me!;
    final mem = memOf(p);
    final ranges = QuranData.juzRanges(_juz);
    return Scaffold(
      appBar: AppBar(title: const Text('📚 Hafalanku')),
      body: Column(children: [
        SizedBox(
          height: 56,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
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
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              const Text('Centang surat yang sudah dihafal. Surat ini masuk ke misi murojaah harian dan jadi tanaman di kebun.', style: TextStyle(color: kMuted)),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.tonal(
                  onPressed: () {
                    for (final r in ranges) {
                      toggleHafalan(app, p, r.s, r.a, r.b, force: true);
                    }
                  },
                  child: Text('✔ Centang semua juz $_juz'),
                ),
              ),
              const SizedBox(height: 10),
              for (final r in ranges)
                Builder(builder: (_) {
                  final s = QuranData.surah(r.s);
                  final secs = sections(r.s, r.a, r.b);
                  final on = secs.where((c) => mem.containsKey(c.key)).length;
                  final whole = r.a == 1 && r.b == s.ayat.length;
                  return SoftCard(
                    onTap: () => toggleHafalan(app, p, r.s, r.a, r.b),
                    child: Row(children: [
                      Icon(on == secs.length ? Icons.check_box : (on > 0 ? Icons.indeterminate_check_box : Icons.check_box_outline_blank), color: on > 0 ? kGreen : kHidden, size: 30),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${s.id}. ${s.name}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          Text('${whole ? '${s.ayat.length} ayat' : 'ayat ${r.a}–${r.b}'}${secs.length > 1 ? ' · ${secs.length} bagian' : ''}', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                        ]),
                      ),
                      Text(s.nameAr, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 22, color: kGreen)),
                    ]),
                  );
                }),
            ],
          ),
        ),
      ]),
    );
  }
}

// ---------- pilih bagian untuk murojaah ----------
class PickMurojaahScreen extends StatelessWidget {
  const PickMurojaahScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.me!;
    final mem = memOf(p);
    final keys = mem.keys.toList()
      ..sort((x, y) {
        final a = parseKey(x);
        final b = parseKey(y);
        return a.s != b.s ? b.s - a.s : a.a - b.a;
      });
    return Scaffold(
      appBar: AppBar(title: const Text('🎤 Murojaah')),
      body: keys.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Belum ada hafalan terdaftar.', style: TextStyle(color: kMuted, fontSize: 16)),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: () => pushScreen(context, const HafalankuScreen()), child: const Text('Isi Hafalanku')),
                ]),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final k in keys)
                  SoftCard(
                    onTap: () => pushScreen(context, MurojaahScreen(queue: [k])),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${medal(mem[k] as Map)} ${secLabel(k)}'.trim(), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                          Text('${parseKey(k).count} ayat', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                        ]),
                      ),
                      resultChip((mem[k] as Map)['last']),
                    ]),
                  ),
              ],
            ),
    );
  }
}

// ---------- murojaah: cek suara otomatis, atau baca lalu nilai sendiri ----------
class MurojaahScreen extends StatefulWidget {
  final List<String> queue;
  const MurojaahScreen({super.key, required this.queue});

  @override
  State<MurojaahScreen> createState() => _MurojaahScreenState();
}

class _MurojaahScreenState extends State<MurojaahScreen> {
  int _qi = 0;
  bool _revealed = false;
  bool _hint = false;
  bool _started = false;
  final Map<int, String> _marks = {};

  // rekam (hanya di mode nilai sendiri; mikrofon tidak bisa dipakai dua sekaligus)
  final AudioRecorder _recorder = AudioRecorder();
  bool _recording = false;
  String? _recPath;
  int _recSecs = 0;
  Timer? _recTimer;
  final AudioPlayer _player = AudioPlayer();
  bool _playing = false;

  // cek suara
  final SpeechToText _stt = SpeechToText();
  bool _voice = false;
  bool _sttInit = false;
  bool _listening = false;
  bool _finishing = false;
  String? _locale;
  String _committed = '';
  String _partial = '';
  List<ExpWord> _exp = [];
  List<int> _st = [];
  int _p = 0;
  int _fails = 0;
  final Set<int> _hinted = {};

  String get _key => widget.queue[_qi];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _voice = AppScope.of(context).db['voice'] != false;
      _setupSection();
    }
  }

  void _setupSection() {
    _exp = expWords(parseKey(_key));
    _st = List<int>.filled(_exp.length, 0);
    _p = 0;
    _hinted.clear();
    _committed = '';
    _partial = '';
    _finishing = false;
    _revealed = false;
    _marks.clear();
  }

  @override
  void dispose() {
    _listening = false;
    _recTimer?.cancel();
    _stt.cancel();
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }

  Future<void> _setMode(bool voice) async {
    if (voice == _voice) return;
    if (_listening) await _toggleMic();
    if (_recording) await _toggleRec();
    if (mounted) setState(() => _voice = voice);
  }

  Future<void> _playBack() async {
    final path = _recPath;
    if (path == null) return;
    if (_playing) {
      await _player.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }
    try {
      setState(() => _playing = true);
      await _player.setFilePath(path);
      await _player.play();
    } catch (_) {
      if (mounted) toast(context, 'Rekaman tidak bisa diputar.');
    }
    if (mounted) setState(() => _playing = false);
  }

  // ----- rekam -----
  Future<void> _toggleRec() async {
    if (_recording) {
      String? path;
      _recTimer?.cancel();
      try {
        path = await _recorder.stop();
      } catch (_) {}
      if (path != null) {
        final f = File(path);
        if (!f.existsSync() || f.lengthSync() < 1000) {
          path = null;
          if (mounted) toast(context, 'Rekaman kosong. Coba rekam lagi, pastikan mikrofon tidak dipakai aplikasi lain.');
        }
      }
      final old = _recPath;
      if (path != null && old != null && old != path) {
        try {
          File(old).deleteSync();
        } catch (_) {}
      }
      if (mounted) {
        setState(() {
          _recording = false;
          _recPath = path ?? _recPath;
        });
      }
      return;
    }
    try {
      debugPrint('REC: cek izin');
      if (!await _recorder.hasPermission()) {
        debugPrint('REC: izin ditolak');
        if (mounted) toast(context, 'Izin mikrofon belum diberikan. Murojaah tetap bisa tanpa rekaman.');
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final path = '${dir.path}/rec_${DateTime.now().millisecondsSinceEpoch}.m4a';
      if (_playing) {
        await _player.stop();
        _playing = false;
      }
      debugPrint('REC: mulai $path');
      await _recorder.start(const RecordConfig(), path: path);
      debugPrint('REC: berjalan');
      _recSecs = 0;
      _recTimer?.cancel();
      _recTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recSecs++);
      });
      if (mounted) setState(() => _recording = true);
    } catch (e) {
      debugPrint('Gagal mulai rekam: $e');
      if (mounted) toast(context, 'Tidak bisa merekam di perangkat ini.');
    }
  }

  Future<void> _reveal() async {
    if (_recording) await _toggleRec();
    if (mounted) setState(() => _revealed = true);
  }

  // ----- cek suara -----
  void _fallback(String msg) {
    if (!mounted) return;
    toast(context, msg);
    setState(() {
      _voice = false;
      _listening = false;
    });
  }

  Future<void> _toggleMic() async {
    if (_listening) {
      _listening = false;
      try {
        await _stt.stop();
      } catch (_) {}
      if (mounted) setState(() {});
      return;
    }
    if (!_sttInit) {
      var ok = false;
      try {
        ok = await _stt.initialize(onStatus: _onStatus, onError: (_) {});
      } catch (_) {}
      if (!ok) {
        _fallback('Cek suara tidak tersedia atau izin mikrofon ditolak. Pakai nilai sendiri dulu ya.');
        return;
      }
      try {
        final ar = (await _stt.locales()).where((l) => l.localeId.toLowerCase().startsWith('ar')).toList();
        if (ar.isEmpty) {
          _fallback('Bahasa Arab belum tersedia untuk pengenalan suara di HP ini. Pakai nilai sendiri dulu ya.');
          return;
        }
        _locale = ar.firstWhere((l) => l.localeId.replaceAll('-', '_').toLowerCase() == 'ar_sa', orElse: () => ar.first).localeId;
      } catch (_) {
        _locale = 'ar_SA';
      }
      _sttInit = true;
    }
    _fails = 0;
    if (mounted) setState(() => _listening = true);
    await _listen();
  }

  Future<void> _listen() async {
    try {
      await _stt.listen(
        onResult: _onResult,
        localeId: _locale,
        listenFor: const Duration(minutes: 3),
        pauseFor: const Duration(seconds: 8),
        listenOptions: SpeechListenOptions(partialResults: true, listenMode: ListenMode.dictation, cancelOnError: false),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _listening = false);
        toast(context, 'Cek suara berhenti. Ketuk mikrofon untuk mencoba lagi.');
      }
    }
  }

  void _onStatus(String status) {
    if (status != 'done' || !_listening || !mounted || _finishing) return;
    if (_partial.isNotEmpty) {
      _committed = '$_committed $_partial'.trim();
      _partial = '';
    }
    _fails++;
    if (_fails > 8) {
      setState(() => _listening = false);
      return;
    }
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (mounted && _listening && !_finishing && !_stt.isListening) _listen();
    });
  }

  void _onResult(SpeechRecognitionResult r) {
    if (!mounted || _finishing) return;
    if (r.finalResult) {
      _committed = '$_committed ${r.recognizedWords}'.trim();
      _partial = '';
    } else {
      _partial = r.recognizedWords;
    }
    if (r.recognizedWords.isNotEmpty) _fails = 0;
    _realign();
  }

  void _realign() {
    final res = alignWords(_exp, arTokens('$_committed $_partial'), _hinted);
    setState(() {
      _st = res.st;
      _p = res.p;
    });
    if (_p >= _exp.length && !_finishing) {
      _finishing = true;
      Future<void>.delayed(const Duration(milliseconds: 600), _finishVoice);
    }
  }

  void _hintWord() {
    if (_p < _exp.length) {
      _hinted.add(_p);
      _realign();
    }
  }

  Future<void> _finishVoice() async {
    _finishing = true;
    _listening = false;
    try {
      await _stt.stop();
    } catch (_) {}
    if (!mounted) return;
    final tot = <int, int>{};
    final ok = <int, int>{};
    final hint = <int, int>{};
    for (var i = 0; i < _exp.length; i++) {
      final n = _exp[i].n;
      tot[n] = (tot[n] ?? 0) + 1;
      if (_st[i] == 1) ok[n] = (ok[n] ?? 0) + 1;
      if (_st[i] == 2) hint[n] = (hint[n] ?? 0) + 1;
    }
    final weak = <int>[];
    for (final n in tot.keys) {
      final acc = (ok[n] ?? 0) / tot[n]!;
      if (!(acc >= 0.9 && (hint[n] ?? 0) == 0)) weak.add(n);
    }
    final acc = _exp.isEmpty ? 0.0 : _st.where((x) => x == 1).length / _exp.length;
    final r = (acc >= 0.9 && _hinted.length <= 1) ? 'l' : (acc >= 0.6 ? 'r' : 'x');
    setState(() => _revealed = true);
    _commit(r, weak, 'suara');
  }

  // ----- simpan hasil -----
  void _saveSelf() {
    final c = parseKey(_key);
    final ns = [for (var n = c.a; n <= c.b; n++) n];
    if (ns.any((n) => !_marks.containsKey(n))) {
      toast(context, 'Nilai semua ayat dulu ya');
      return;
    }
    final vals = ns.map((n) => _marks[n]!).toList();
    final r = vals.contains('x') ? 'x' : (vals.contains('r') ? 'r' : 'l');
    _commit(r, ns.where((n) => _marks[n] != 'l').toList(), 'sendiri');
  }

  void _commit(String r, List<int> weak, String how) {
    final app = AppScope.of(context);
    final p = app.me!;
    applyResult(app, p, _key, r, weak);
    for (final old in addRec(app, p, key: _key, r: r, how: how, path: _recPath)) {
      try {
        File(old).deleteSync();
      } catch (_) {}
    }
    final hadRec = _recPath != null;
    _recPath = null;
    final sticker = reward(app, p, 'M:$_key', r == 'l' ? 3 : (r == 'r' ? 2 : 1), 0);
    final m = memOf(p)[_key] as Map;
    final more = _qi < widget.queue.length - 1;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Text(r == 'l' ? '🌟' : (r == 'r' ? '💪' : '🌱'), style: const TextStyle(fontSize: 48)),
        title: Text(r == 'l' ? 'MasyaAllah, lancar!' : (r == 'r' ? 'Bagus, sedikit lagi!' : 'Tidak apa-apa, kita ulang besok ya'), textAlign: TextAlign.center),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${secLabel(_key)}${how == 'suara' && _hinted.isNotEmpty ? ' · dibantu ${_hinted.length} kata' : ''}', style: const TextStyle(color: Colors.black54)),
          if (how == 'suara' && weak.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4), child: Text('Perlu diulang: ayat ${weak.join(', ')}', style: const TextStyle(color: Colors.black54, fontSize: 13))),
          const SizedBox(height: 8),
          Text(r == 'l' ? 'Diulang lagi ${dayDiff(app.today, '${m['due']}')} hari lagi.' : 'Ayat yang ragu atau lupa muncul lagi besok.', textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 13)),
          if (hadRec) const Padding(padding: EdgeInsets.only(top: 6), child: Text('🎙️ Rekaman tersimpan untuk Ibu.', style: TextStyle(color: kMuted, fontSize: 13))),
          if (sticker.isNotEmpty) ...[const SizedBox(height: 8), Text(sticker, style: const TextStyle(fontSize: 48)), const Text('Kartu hadiah baru! 🎁', style: TextStyle(fontWeight: FontWeight.w800))],
        ]),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          if (more)
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                setState(() {
                  _qi++;
                  _setupSection();
                });
              },
              child: const Text('Lanjut misi ▶'),
            ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(_setupSection);
            },
            child: const Text('🔁 Ulangi'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
            },
            child: Text(more ? 'Berhenti dulu' : 'Selesai'),
          ),
        ],
      ),
    );
  }

  // ----- tampilan -----
  @override
  Widget build(BuildContext context) {
    final c = parseKey(_key);
    final ayat = ayatOf(c);
    const hidden = TextStyle(color: Colors.transparent, decoration: TextDecoration.underline, decorationStyle: TextDecorationStyle.dashed, decorationColor: kHidden, decorationThickness: 2);
    const shadow = TextStyle(color: Color(0x2E0E7C66));

    Widget judge(int n) {
      Widget b(String v, String label, Color col) {
        final sel = _marks[n] == v;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: Material(
              color: sel ? col : const Color(0xFFF4EFE2),
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => setState(() => _marks[n] = v),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(label, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: sel ? (v == 'r' ? const Color(0xFF4A3600) : Colors.white) : kInk)),
                ),
              ),
            ),
          ),
        );
      }

      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [b('l', '✓ Lancar', kGreen), b('r', '⚠ Ragu', const Color(0xFFFFB703)), b('x', '✗ Lupa', const Color(0xFFE5484D))]),
      );
    }

    // teks satu ayat
    Widget ayahText(Ayah x) {
      final spans = <InlineSpan>[];
      if (_voice) {
        for (var i = 0; i < _exp.length; i++) {
          if (_exp[i].n != x.n) continue;
          final s = _st[i];
          TextStyle? style;
          if (s == 1) {
            style = const TextStyle(color: kGreenDark);
          } else if (s == 2) {
            style = const TextStyle(color: Color(0xFFC77D00));
          } else if (s == 3 || _revealed) {
            style = const TextStyle(color: Color(0xFFE5484D), backgroundColor: Color(0xFFFFE9E9));
          } else {
            style = (i == _p && _listening) ? hidden.copyWith(backgroundColor: kHighlight) : (_hint ? shadow : hidden);
          }
          spans.add(TextSpan(text: '${_exp[i].raw} ', style: style));
        }
      } else {
        final w = x.ar.split(RegExp(r'\s+'));
        if (_revealed) {
          spans.add(TextSpan(text: x.ar));
        } else if (_hint && w.length > 1) {
          spans.add(TextSpan(text: w.first));
          spans.add(TextSpan(text: ' ${w.sublist(1).join(' ')}', style: hidden));
        } else {
          spans.add(TextSpan(text: x.ar, style: hidden));
        }
      }
      spans.add(TextSpan(text: ' ۝${arDigits(x.n)}', style: const TextStyle(color: kGreen, fontSize: 20)));
      return Text.rich(TextSpan(children: spans), textDirection: TextDirection.rtl, style: _arStyle);
    }

    final heard = '$_committed $_partial'.trim().split(RegExp(r'\s+'));
    final heardTail = heard.length > 8 ? heard.sublist(heard.length - 8).join(' ') : heard.join(' ');
    final done = _st.where((x) => x == 1 || x == 2).length;

    String help;
    if (_voice) {
      help = _listening ? 'Mendengarkan… bacalah dari awal 🎧' : (_p > 0 ? 'Ketuk mikrofon untuk melanjutkan.' : 'Ketuk mikrofon, lalu baca tanpa melihat ✨');
    } else if (_revealed) {
      help = 'Nilai tiap ayat dengan jujur 😊';
    } else {
      help = _recording
          ? '🔴 Merekam… baca semua ayat dari hafalanmu.'
          : (_recPath != null ? 'Rekaman tersimpan ✓ Dengar dulu kalau mau, lalu ketuk "Lihat & nilai".' : 'Ketuk "Mulai rekam", baca dari hafalanmu, lalu ketuk "Lihat & nilai".');
    }

    Widget bottom;
    if (_voice) {
      bottom = Column(mainAxisSize: MainAxisSize.min, children: [
        Text(heardTail, maxLines: 1, overflow: TextOverflow.ellipsis, textDirection: TextDirection.rtl, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 17, color: Colors.black38)),
        const SizedBox(height: 4),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          OutlinedButton(onPressed: _finishing ? null : _hintWord, child: const Text('💡 Bantu 1 kata')),
          const SizedBox(width: 12),
          IconButton.filled(
            tooltip: _listening ? 'Berhenti mendengarkan' : 'Mulai membaca',
            iconSize: 38,
            style: IconButton.styleFrom(backgroundColor: _listening ? const Color(0xFFE5484D) : kGreen, padding: const EdgeInsets.all(16)),
            onPressed: _finishing ? null : _toggleMic,
            icon: Icon(_listening ? Icons.stop : Icons.mic),
          ),
          const SizedBox(width: 12),
          OutlinedButton(onPressed: _finishing ? null : _finishVoice, child: const Text('✅ Selesai')),
        ]),
        const Padding(
          padding: EdgeInsets.only(top: 6),
          child: Text('Mode ini tidak merekam. Untuk rekaman Ibu, pilih "Rekam & nilai" di atas.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black38, fontSize: 12)),
        ),
      ]);
    } else if (_revealed) {
      bottom = Row(children: [
        OutlinedButton(
          onPressed: () => setState(() {
            for (final x in ayat) {
              _marks[x.n] = 'l';
            }
          }),
          child: const Text('✓ Semua lancar'),
        ),
        const SizedBox(width: 10),
        Expanded(child: FilledButton(onPressed: _saveSelf, child: const Text('Simpan penilaian'))),
      ]);
    } else {
      final canRec = AppScope.of(context).db['recOn'] != false;
      String mmss(int s) => '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
      bottom = Column(mainAxisSize: MainAxisSize.min, children: [
        if (canRec)
          Row(children: [
            Expanded(
              child: FilledButton.tonal(
                key: const Key('rec'),
                style: FilledButton.styleFrom(backgroundColor: _recording ? const Color(0xFFFFE0E0) : null),
                onPressed: _toggleRec,
                child: Text(_recording ? '■ Berhenti merekam  ${mmss(_recSecs)}' : (_recPath != null ? '🎙️ Rekam ulang' : '🎙️ Mulai rekam')),
              ),
            ),
            if (_recPath != null && !_recording) ...[
              const SizedBox(width: 10),
              OutlinedButton(key: const Key('playback'), onPressed: _playBack, child: Text(_playing ? '■ Stop' : '▶ Dengar')),
            ],
          ]),
        if (canRec) const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: FilledButton(key: const Key('reveal'), onPressed: _reveal, child: const Text('👀 Lihat & nilai'))),
      ]);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.queue.length > 1 ? '${secLabel(_key)} (${_qi + 1}/${widget.queue.length})' : secLabel(_key)),
        actions: [
          if (_voice) Center(child: Padding(padding: const EdgeInsets.only(right: 4), child: Text('${_exp.isEmpty ? 0 : (done * 100 ~/ _exp.length)}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)))),
          if (!_revealed)
            TextButton(
              onPressed: () => setState(() => _hint = !_hint),
              child: Text(_hint ? '✓ Hint' : 'Hint', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
            ),
        ],
      ),
      body: Column(children: [
        if (_voice) LinearProgressIndicator(value: _exp.isEmpty ? 0 : done / _exp.length, color: kGold, backgroundColor: kGreenDark, minHeight: 8),
        if (!_revealed && !_finishing && _p == 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('🎤 Cek suara')),
                ButtonSegment(value: false, label: Text('🎙️ Rekam & nilai')),
              ],
              selected: {_voice},
              showSelectedIcon: false,
              onSelectionChanged: (s) => _setMode(s.first),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Text(help, textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontSize: 13)),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            children: [
              if (c.a == 1 && c.s != 1 && c.s != 9) Text(kBismillah, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _arStyle.copyWith(color: kGreenDark)),
              for (final x in ayat)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    ayahText(x),
                    if (_revealed && !_voice) judge(x.n),
                  ]),
                ),
              if (_voice)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text('Cek suara adalah perkiraan mesin dan bisa keliru, terutama untuk suara anak. Tajwid dan makhraj tetap perlu disimak Ibu atau ustadzah.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black38, fontSize: 12)),
                ),
            ],
          ),
        ),
        Container(
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE8D9A8), width: 3))),
          padding: const EdgeInsets.all(12),
          child: SafeArea(top: false, child: bottom),
        ),
      ]),
    );
  }
}

// ---------- kebun hafalan ----------
class KebunScreen extends StatelessWidget {
  const KebunScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.me!;
    final today = app.today;
    final mem = memOf(p);
    final keys = mem.keys.toList()
      ..sort((x, y) {
        final a = parseKey(x);
        final b = parseKey(y);
        return a.s != b.s ? b.s - a.s : a.a - b.a;
      });
    final air = airOf(p);
    final plants = {for (final k in keys) k: plantOf(mem[k] as Map, today)};
    final haus = plants.values.where((x) => x.haus).length;
    final seeds = plants.values.where((x) => x.seed).length;
    final deco = [for (final d in kDeco) if (air >= (d[0] as int)) d[1] as String];
    final next = kDeco.where((d) => air < (d[0] as int)).toList();
    final mission = missionFor(p, today);

    void openPlant(String k) {
      final m = mem[k] as Map;
      final pl = plants[k]!;
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Text('${pl.emoji}${pl.fruit}', style: const TextStyle(fontSize: 54)),
          title: Text(secLabel(k), textAlign: TextAlign.center),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(
              pl.seed ? 'Benih ini belum pernah dimurojaah.' : (pl.haus ? 'Sudah waktunya diulang. Siram dengan murojaah ya!' : 'Masih segar. Diulang lagi ${dayDiff(today, '${m['due']}')} hari lagi.'),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Row(mainAxisSize: MainAxisSize.min, children: [const Text('Hasil terakhir: '), resultChip(m['last'])]),
            if (medal(m).isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text('${medal(m)} Lolos uji ingat ${m['pass']} hari')),
          ]),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                pushScreen(context, MurojaahScreen(queue: [k]));
              },
              child: const Text('🎤 Murojaah sekarang'),
            ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('🌳 Kebun Hafalan'), actions: [Center(child: Padding(padding: const EdgeInsets.only(right: 16), child: Text('💧 $air', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800))))]),
      body: keys.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('🌰', style: TextStyle(fontSize: 60)),
                  const Text('Kebunmu masih kosong', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  const Text('Pilih surat yang sudah kamu hafal, nanti tiap surat jadi satu tanaman.', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: () => pushScreen(context, const HafalankuScreen()), child: const Text('Isi Hafalanku')),
                ]),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFBFE8FF), Color(0xFFE9F8FF), Color(0xFFD9F2C9)]),
                  ),
                  padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
                  child: Column(children: [
                    Row(children: [
                      const SizedBox(width: 8),
                      Expanded(child: Text(deco.join('  '), style: const TextStyle(fontSize: 24))),
                      const Text('☀️', style: TextStyle(fontSize: 36)),
                      const SizedBox(width: 8),
                    ]),
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      childAspectRatio: 0.82,
                      children: [
                        for (final k in keys)
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => openPlant(k),
                            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                              Stack(alignment: Alignment.topRight, clipBehavior: Clip.none, children: [
                                Opacity(
                                  opacity: plants[k]!.haus ? 0.45 : 1,
                                  child: Text(plants[k]!.emoji, style: TextStyle(fontSize: plants[k]!.stage == 0 ? 28 : (plants[k]!.stage == 1 ? 34 : 44))),
                                ),
                                if (plants[k]!.haus) const Positioned(right: -12, top: -4, child: Text('💧', style: TextStyle(fontSize: 18))),
                                if (!plants[k]!.haus && plants[k]!.fruit.isNotEmpty) Positioned(right: -8, top: 0, child: Text(plants[k]!.fruit, style: const TextStyle(fontSize: 16))),
                              ]),
                              Container(height: 10, margin: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: const Color(0xFF8A5A2B), borderRadius: BorderRadius.circular(8))),
                              const SizedBox(height: 4),
                              Text('${medal(mem[k] as Map)} ${secLabel(k)}'.trim(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                              Text(plants[k]!.text, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: plants[k]!.haus ? const Color(0xFFB4232A) : Colors.black54, fontWeight: plants[k]!.haus ? FontWeight.w800 : FontWeight.normal)),
                              const SizedBox(height: 6),
                            ]),
                          ),
                      ],
                    ),
                  ]),
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  Chip(label: Text('🌳 ${keys.length} tanaman')),
                  Chip(label: Text('🥀 $haus haus')),
                  if (seeds > 0) Chip(label: Text('🌰 $seeds benih')),
                ]),
                const SizedBox(height: 8),
                SoftCard(
                  color: kSoft,
                  child: Text(
                    'Tiap bagian hafalan adalah satu tanaman. Murojaah lancar membuatnya tumbuh; kalau waktunya diulang tiba, tanaman jadi haus. Ketuk tanaman untuk menyiramnya dengan murojaah.'
                    '${next.isNotEmpty ? '\n💧 Air dari game: ${(next.first[0] as int) - air} lagi untuk mengundang ${next.first[1]} ke kebun.' : ''}',
                    style: const TextStyle(color: kGreenDark, height: 1.4),
                  ),
                ),
                if (mission.isNotEmpty)
                  FilledButton(
                    onPressed: () => pushScreen(context, MurojaahScreen(queue: mission)),
                    child: Text(haus > 0 ? '💧 Siram yang haus ($haus)' : '🌰 Tanam benih: mulai misi hari ini'),
                  ),
              ],
            ),
    );
  }
}

// ---------- lencana ----------
class LencanaScreen extends StatelessWidget {
  const LencanaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.me!;
    final si = streakInfo(p, app.today);
    final bestSaved = (p['best'] as num?)?.toInt() ?? 0;
    final best = si.n > bestSaved ? si.n : bestSaved;
    final mem = memOf(p);
    int passOf(String k) => ((mem[k] as Map)['pass'] as num?)?.toInt() ?? 0;
    int cnt(int t) => mem.keys.where((k) => passOf(k) >= t).length;
    final got = mem.keys.where((k) => passOf(k) > 0).toList()..sort((x, y) => passOf(y) - passOf(x));
    final stars = totalStars(p);
    final nSticker = stars ~/ kStarsPerSticker;

    Widget badge(String e, String label, bool on) => Opacity(
          opacity: on ? 1 : 0.35,
          child: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: const Border(bottom: BorderSide(color: kLine, width: 2))),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(e, style: const TextStyle(fontSize: 32)),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w700)),
            ]),
          ),
        );

    Widget grid(List<Widget> children) => GridView.count(crossAxisCount: 3, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 1.05, children: children);

    return Scaffold(
      appBar: AppBar(title: const Text('🏅 Lencana')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            child: Row(children: [
              const Text('🔥', style: TextStyle(fontSize: 34)),
              const SizedBox(width: 10),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${si.n} hari', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                Text('istiqamah · terbaik $best hari', style: const TextStyle(color: Colors.black54, fontSize: 13)),
              ]),
            ]),
          ),
          SoftCard(
            color: kSoft,
            child: Text('Hari udzur minggu ini: ${si.udz}/2 terpakai.\nBoleh libur 2 hari per minggu (sakit, bepergian, haid untuk kakak) tanpa memutus istiqamah.', style: const TextStyle(color: kGreenDark, height: 1.4)),
          ),
          const SectionTitle('Lencana Istiqamah'),
          grid([
            for (final b in const [[3, '🌱'], [7, '🔥'], [14, '⭐'], [30, '🌙'], [60, '💎'], [100, '👑']]) badge(b[1] as String, '${b[0]} hari', best >= (b[0] as int)),
          ]),
          const SectionTitle('Lencana Mutqin'),
          grid([
            badge('🥉', '${cnt(7)} bagian\nuji 7 hari', cnt(7) > 0),
            badge('🥈', '${cnt(14)} bagian\nuji 14 hari', cnt(14) > 0),
            badge('🥇', '${cnt(30)} bagian\nuji 30 hari', cnt(30) > 0),
          ]),
          const SizedBox(height: 10),
          const SoftCard(
            color: kSoft,
            child: Text('Mutqin bukan soal cepat. Lencana ini didapat kalau hafalan tetap lancar setelah lama tidak dibaca: 7, 14, lalu 30 hari.', style: TextStyle(color: kGreenDark, height: 1.4)),
          ),
          for (final k in got)
            SoftCard(
              child: Row(children: [
                Expanded(child: Text(secLabel(k), style: const TextStyle(fontWeight: FontWeight.w800))),
                Text('lolos uji ${passOf(k)} hari  ', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                Text(medal(mem[k] as Map), style: const TextStyle(fontSize: 24)),
              ]),
            ),
          SectionTitle('Kartu hadiah · ⭐ $stars'),
          const Text('Kumpulkan $kStarsPerSticker bintang untuk membuka 1 kartu hadiah.', style: TextStyle(color: kMuted)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 5,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (var i = 0; i < kStickers.length; i++)
                Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: i < nSticker ? Colors.white : const Color(0xFFF1ECE0), borderRadius: BorderRadius.circular(14)),
                  child: Text(i < nSticker ? kStickers[i] : '🔒', style: TextStyle(fontSize: i < nSticker ? 28 : 18)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
