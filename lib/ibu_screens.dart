import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'core.dart';
import 'hafalan_screens.dart';
import 'logic.dart';
import 'screens.dart';

const _arStyle = TextStyle(fontFamily: 'AmiriQuran', fontSize: 26, height: 2.0, color: kInk);

Future<void> shareText(BuildContext context, String text) async {
  try {
    await SharePlus.instance.share(ShareParams(text: text));
  } catch (_) {
    if (context.mounted) toast(context, 'Tidak bisa membuka menu bagikan di perangkat ini.');
  }
}

// ---------- mode ibu ----------
class IbuScreen extends StatefulWidget {
  const IbuScreen({super.key});

  @override
  State<IbuScreen> createState() => _IbuScreenState();
}

class _IbuScreenState extends State<IbuScreen> {
  String? _pid;
  final AudioPlayer _player = AudioPlayer();
  String? _playingId;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((st) {
      if (st.processingState == ProcessingState.completed && mounted) setState(() => _playingId = null);
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _play(Map<String, dynamic> rec) async {
    final id = '${rec['id']}';
    if (_playingId == id) {
      await _player.stop();
      if (mounted) setState(() => _playingId = null);
      return;
    }
    final path = rec['path'];
    if (path is! String || !File(path).existsSync()) {
      toast(context, 'Berkas rekaman tidak ditemukan.');
      return;
    }
    try {
      setState(() => _playingId = id);
      await _player.setFilePath(path);
      _player.play();
    } catch (_) {
      if (mounted) {
        setState(() => _playingId = null);
        toast(context, 'Tidak bisa memutar rekaman.');
      }
    }
  }

  Future<void> _changePin() async {
    final app = AppScope.of(context);
    final ctrl = TextEditingController();
    final v = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('PIN baru (4 angka)'),
        content: TextField(controller: ctrl, autofocus: true, obscureText: true, maxLength: 4, keyboardType: TextInputType.number),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(ctx, ctrl.text.trim()), child: const Text('Simpan')),
        ],
      ),
    );
    if (v == null || !mounted) return;
    if (v.length != 4 || int.tryParse(v) == null) {
      toast(context, 'PIN harus 4 angka');
      return;
    }
    app.setValue('pin', v);
    toast(context, 'PIN diganti');
  }

  String _when(dynamic t) {
    final d = DateTime.fromMillisecondsSinceEpoch((t as num?)?.toInt() ?? 0);
    return '${d.day}/${d.month} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final profiles = app.profiles.whereType<Map<String, dynamic>>().toList();
    final p = profiles.firstWhere((x) => x['id'] == _pid, orElse: () => app.me!);
    final today = app.today;
    final s = statsOf(p, today);
    final mem = memOf(p);
    final prem = app.isPrem;
    final paid = app.db['prem'] == true;
    final tl = app.trialLeft;
    final recs = recsOf(p).whereType<Map<String, dynamic>>().take(25).toList();
    final gm = gmissOf(p).entries.toList()..sort((a, b) => ((b.value as num?) ?? 0).compareTo((a.value as num?) ?? 0));
    final keys = mem.keys.toList()
      ..sort((x, y) {
        final a = parseKey(x);
        final b = parseKey(y);
        return a.s != b.s ? b.s - a.s : a.a - b.a;
      });

    Widget kpi(String value, String label) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: const Border(bottom: BorderSide(color: kLine, width: 2))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(value, style: const TextStyle(color: kGreen, fontSize: 26, fontWeight: FontWeight.w800)),
            Text(label, style: const TextStyle(color: Colors.black54, fontSize: 13)),
          ]),
        );

    Widget row(String a, String b, String c) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Expanded(flex: 5, child: Text(a, style: const TextStyle(fontSize: 13))),
            Expanded(flex: 3, child: Text(b, style: const TextStyle(fontSize: 13))),
            Expanded(flex: 3, child: Text(c, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700))),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('👩 Mode Ibu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (profiles.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Wrap(spacing: 8, runSpacing: 8, children: [
                for (final x in profiles) ChoiceChip(label: Text('${x['av'] ?? ''} ${x['name'] ?? ''}'), selected: x['id'] == p['id'], onSelected: (_) => setState(() => _pid = x['id'] as String?)),
              ]),
            ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.0,
            children: [
              kpi('🔥 ${s.si.n}', 'hari istiqamah'),
              kpi('${s.sesi}', 'sesi murojaah 7 hari'),
              kpi('${s.ayat}', 'ayat terdaftar hafal'),
              kpi('${s.jatuhTempo}', 'jatuh tempo diulang'),
            ],
          ),
          const SizedBox(height: 12),
          // paket
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(paid ? '👑 Premium Keluarga aktif' : (tl > 0 ? '🎁 Masa coba Premium · sisa $tl hari' : 'Paket Gratis'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(prem ? '30 juz terbuka, sampai 4 anak, laporan ustadzah, tanpa iklan.' : 'Juz 30 gratis selamanya, 1 anak. Iklan hanya di layar Ibu ini, tidak pernah di layar anak.', style: const TextStyle(color: Colors.black54, height: 1.4)),
              const Divider(height: 20),
              row('', 'Gratis', 'Premium'),
              row('Baca, murottal, hafalan', 'Juz 30', '30 juz'),
              row('Anak', '1', 'sampai 4'),
              row('Game & kebun', '✓', '✓'),
              row('Laporan ustadzah', '–', '✓'),
              row('Iklan', 'di layar Ibu', 'tanpa iklan'),
              row('Harga', 'Rp 0', 'Rp 9.900/bln · Rp 99.000/thn'),
              const SizedBox(height: 8),
              const Text('Simulasi: tidak ada pembayaran di versi uji ini.', style: TextStyle(color: kMuted, fontSize: 12)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (!paid && app.db['trial'] == null) FilledButton.tonal(onPressed: () => app.setValue('trial', app.today), child: const Text('Coba gratis 14 hari')),
                if (!paid) FilledButton(onPressed: () => app.setValue('prem', true), child: const Text('Aktifkan Premium (simulasi)')),
                if (paid) OutlinedButton(onPressed: () => app.setValue('prem', false), child: const Text('Kembali ke Gratis')),
                if (!paid && app.db['trial'] != null) OutlinedButton(onPressed: () => app.setValue('trial', null), child: const Text('Ulangi masa coba (tes)')),
              ]),
            ]),
          ),
          Row(children: [
            Expanded(child: FilledButton.tonal(onPressed: () => pushScreen(context, KartuScreen(profile: p)), child: const Text('🖼️ Kartu capaian'))),
            const SizedBox(width: 10),
            Expanded(child: FilledButton.tonal(onPressed: () => shareText(context, reportText(p, today, weekly: false)), child: const Text('📤 Ringkasan'))),
          ]),
          const SizedBox(height: 8),
          FilledButton.tonal(
            onPressed: () => prem ? shareText(context, reportText(p, today, weekly: true)) : toast(context, 'Laporan mingguan ustadzah ada di Premium.'),
            child: Text(prem ? '👩‍🏫 Laporan mingguan ustadzah' : '👩‍🏫 Laporan mingguan ustadzah 🔒'),
          ),
          if (!prem)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: const Color(0xFFFBF6E8), borderRadius: BorderRadius.circular(16), border: Border.all(color: kHidden, width: 2)),
              child: const Text('IKLAN (CONTOH)\nSlot iklan versi gratis. Tidak muncul untuk Premium.', textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 13)),
            ),

          const SectionTitle('⚠ Perlu perhatian'),
          if (s.weak.isEmpty)
            SoftCard(child: Text(s.bagian == 0 ? 'Hafalan belum diisi. Buka "Hafalanku" di layar anak.' : 'Belum ada yang ragu atau lupa. Alhamdulillah 🌟', style: const TextStyle(color: Colors.black54)))
          else
            for (final k in s.weak.take(12))
              SoftCard(
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(secLabel(k), style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(
                        '${((mem[k] as Map)['weak'] is List && ((mem[k] as Map)['weak'] as List).isNotEmpty) ? 'ayat ${((mem[k] as Map)['weak'] as List).join(', ')} · ' : ''}diulang ${(mem[k] as Map)['n'] ?? 0}×',
                        style: const TextStyle(color: Colors.black54, fontSize: 13),
                      ),
                    ]),
                  ),
                  resultChip((mem[k] as Map)['last']),
                  const SizedBox(width: 8),
                  FilledButton.tonal(onPressed: () => pushScreen(context, SetoranScreen(profile: p, secKey: k)), child: const Text('Simak')),
                ]),
              ),
          if (s.belumPernah > 0) Text('${s.belumPernah} bagian belum pernah dimurojaah.', style: const TextStyle(color: Colors.black54, fontSize: 13)),

          if (gm.isNotEmpty) ...[
            const SectionTitle('🎮 Sering salah di game'),
            for (final e in gm.take(5))
              SoftCard(
                child: Row(children: [
                  Expanded(child: Text('${QuranData.surah(int.parse(e.key.split(':')[0])).name} ayat ${e.key.split(':')[1]}', style: const TextStyle(fontWeight: FontWeight.w800))),
                  Text('${e.value}× salah', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                ]),
              ),
          ],

          const SectionTitle('🎙️ Sesi & rekaman terbaru'),
          if (recs.isEmpty)
            const SoftCard(child: Text('Belum ada sesi murojaah.', style: TextStyle(color: Colors.black54)))
          else
            for (final r in recs)
              SoftCard(
                child: Row(children: [
                  r['path'] is String
                      ? IconButton.filledTonal(tooltip: 'Putar rekaman', onPressed: () => _play(r), icon: Icon(_playingId == '${r['id']}' ? Icons.stop : Icons.play_arrow))
                      : const SizedBox(width: 48, child: Center(child: Text('—', style: TextStyle(color: Colors.black26)))),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(secLabel('${r['key']}'), style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${_when(r['t'])} · ${r['how'] == 'ibu' ? 'disimak Ibu' : (r['how'] == 'suara' ? 'cek suara' : 'nilai sendiri')}${r['edited'] == true ? ' · dikoreksi Ibu' : ''}', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                    ]),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () {
                      final next = correctRec(app, p, r);
                      toast(context, 'Hasil dikoreksi: ${const {'l': 'Lancar', 'r': 'Ragu', 'x': 'Lupa'}[next]}');
                    },
                    child: Padding(padding: const EdgeInsets.all(4), child: resultChip(r['r'])),
                  ),
                ]),
              ),
          const SoftCard(
            color: kSoft,
            child: Text('Hasil cek suara adalah perkiraan mesin, dan nilai sendiri dibuat anak. Ketuk label hasil untuk mengoreksi. Tajwid dan makhraj tetap perlu disimak Ibu atau ustadzah.', style: TextStyle(color: kGreenDark, height: 1.4)),
          ),

          const SectionTitle('✍️ Setoran ke Ibu'),
          const Text('Anak membaca, Ibu melihat teks lalu menilai per ayat. Ibu tidak perlu hafal.', style: TextStyle(color: Colors.black54)),
          const SizedBox(height: 8),
          if (keys.isEmpty)
            const Text('Belum ada hafalan terdaftar.', style: TextStyle(color: Colors.black54))
          else
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final k in keys)
                ActionChip(
                  label: Text('${secLabel(k)} · ${const {'l': 'Lancar', 'r': 'Ragu', 'x': 'Lupa'}[(mem[k] as Map)['last']] ?? 'Belum'}'),
                  onPressed: () => pushScreen(context, SetoranScreen(profile: p, secKey: k)),
                ),
            ]),

          const SectionTitle('⚙️ Lainnya'),
          Align(alignment: Alignment.centerLeft, child: OutlinedButton(onPressed: _changePin, child: const Text('Ganti PIN'))),
          const SectionTitle('🧪 Alat uji'),
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Tanggal aplikasi: ${app.today}${app.dayOffset > 0 ? ' (maju ${app.dayOffset} hari)' : ''}'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                OutlinedButton(onPressed: () => app.setValue('dayOffset', app.dayOffset + 1), child: const Text('Majukan 1 hari')),
                OutlinedButton(onPressed: () => app.setValue('dayOffset', app.dayOffset + 7), child: const Text('Majukan 7 hari')),
                if (app.dayOffset > 0) OutlinedButton(onPressed: () => app.setValue('dayOffset', 0), child: const Text('Tanggal asli')),
              ]),
            ]),
          ),
        ],
      ),
    );
  }
}

// ---------- setoran ke ibu ----------
class SetoranScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  final String secKey;
  const SetoranScreen({super.key, required this.profile, required this.secKey});

  @override
  State<SetoranScreen> createState() => _SetoranScreenState();
}

class _SetoranScreenState extends State<SetoranScreen> {
  final Map<int, String> _marks = {};

  void _save() {
    final app = AppScope.of(context);
    final c = parseKey(widget.secKey);
    final ns = [for (var n = c.a; n <= c.b; n++) n];
    if (ns.any((n) => !_marks.containsKey(n))) {
      toast(context, 'Nilai semua ayat dulu');
      return;
    }
    final vals = ns.map((n) => _marks[n]!).toList();
    final r = vals.contains('x') ? 'x' : (vals.contains('r') ? 'r' : 'l');
    applyResult(app, widget.profile, widget.secKey, r, ns.where((n) => _marks[n] != 'l').toList());
    for (final old in addRec(app, widget.profile, key: widget.secKey, r: r, how: 'ibu')) {
      try {
        File(old).deleteSync();
      } catch (_) {}
    }
    toast(context, 'Setoran tersimpan: ${const {'l': 'Lancar', 'r': 'Ragu', 'x': 'Lupa'}[r]}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = parseKey(widget.secKey);
    final ayat = ayatOf(c);
    Widget b(int n, String v, String label, Color col) {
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

    return Scaffold(
      appBar: AppBar(title: Text('Setoran: ${secLabel(widget.secKey)}')),
      body: Column(children: [
        Expanded(
          child: ListView(padding: const EdgeInsets.all(16), children: [
            Text('${widget.profile['av'] ?? ''} ${widget.profile['name'] ?? ''}', textAlign: TextAlign.center, style: const TextStyle(color: kMuted, fontWeight: FontWeight.w800)),
            if (c.a == 1 && c.s != 1 && c.s != 9) Text(kBismillah, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _arStyle.copyWith(color: kGreenDark)),
            for (final x in ayat)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text('${x.ar} ۝${arDigits(x.n)}', textDirection: TextDirection.rtl, style: _arStyle),
                  Row(children: [b(x.n, 'l', '✓ Lancar', kGreen), b(x.n, 'r', '⚠ Ragu', const Color(0xFFFFB703)), b(x.n, 'x', '✗ Lupa', const Color(0xFFE5484D))]),
                ]),
              ),
          ]),
        ),
        Container(
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE8D9A8), width: 3))),
          padding: const EdgeInsets.all(12),
          child: SafeArea(
            top: false,
            child: Row(children: [
              OutlinedButton(
                onPressed: () => setState(() {
                  for (final x in ayat) {
                    _marks[x.n] = 'l';
                  }
                }),
                child: const Text('✓ Semua lancar'),
              ),
              const SizedBox(width: 10),
              Expanded(child: FilledButton(onPressed: _save, child: const Text('Simpan setoran'))),
            ]),
          ),
        ),
      ]),
    );
  }
}

// ---------- kartu capaian ----------
class KartuScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  const KartuScreen({super.key, required this.profile});

  @override
  State<KartuScreen> createState() => _KartuScreenState();
}

class _KartuScreenState extends State<KartuScreen> {
  final GlobalKey _key = GlobalKey();
  bool _busy = false;

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final boundary = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/kartu-capaian.png');
      await file.writeAsBytes(data!.buffer.asUint8List());
      await SharePlus.instance.share(ShareParams(files: [XFile(file.path)], text: 'MasyaAllah, ${widget.profile['name'] ?? ''} istiqamah murojaah!'));
    } catch (_) {
      if (mounted) toast(context, 'Kartu tidak bisa dibagikan di perangkat ini.');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = widget.profile;
    final s = statsOf(p, app.today);

    Widget stat(String e, String v, String label) => Expanded(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
            decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(16)),
            child: Column(children: [
              Text(e, style: const TextStyle(fontSize: 22)),
              Text(v, style: const TextStyle(color: kGreen, fontSize: 28, fontWeight: FontWeight.w800)),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, fontSize: 11, fontWeight: FontWeight.w700)),
            ]),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('🖼️ Kartu capaian')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Center(
          child: RepaintBoundary(
            key: _key,
            child: Container(
              width: 340,
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
              decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [kGreen, kGreenDark])),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Kartu Capaian Murojaah', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: kPaper, borderRadius: BorderRadius.circular(24)),
                  child: Column(children: [
                    ProfileAvatar(p, size: 84),
                    const SizedBox(height: 8),
                    Text('MasyaAllah, ${p['name'] ?? ''}!', textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: kInk)),
                    Text(tanggalPanjang(app.today), style: const TextStyle(color: kMuted, fontSize: 13)),
                    const SizedBox(height: 12),
                    Row(children: [stat('🔥', '${s.si.n}', 'hari istiqamah'), stat('📖', '${s.ayat}', 'ayat dijaga'), stat('🏅', '${s.mutqin}', 'bagian mutqin')]),
                    const SizedBox(height: 12),
                    Text('⭐ ${totalStars(p)} bintang   💧 ${airOf(p)} air kebun', style: const TextStyle(color: Color(0xFF4A3600), fontWeight: FontWeight.w800)),
                  ]),
                ),
                const SizedBox(height: 12),
                const Text('Susun Ayat · teman murojaah anak', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _busy ? null : _share, child: const Text('📤 Bagikan (Status WhatsApp, dll.)')),
        const SizedBox(height: 6),
        const Text('Kartu memuat nama dan foto atau avatar anak. Bagikan hanya ke orang yang Ibu kenal.', textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 12)),
      ]),
    );
  }
}
