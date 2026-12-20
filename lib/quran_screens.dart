import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

import 'core.dart';

const _arStyle = TextStyle(fontFamily: 'AmiriQuran', fontSize: 27, height: 2.1, color: kInk);

/// Membuka pembaca; menolak (dengan pesan) kalau isinya terkunci untuk paket gratis.
void openReader(BuildContext context, String type, int id, {int? at}) {
  final app = AppScope.of(context);
  final locked = type == 's' ? app.lockedSurah(id) : app.lockedJuz(id);
  if (locked) {
    showLockDialog(context, type == 's' ? 'Surah ini ada di Premium' : 'Juz ini ada di Premium');
    return;
  }
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ReaderScreen(type: type, id: id, at: at)));
}

// ---------- daftar: per surah / per juz / penanda ----------
class QuranListScreen extends StatelessWidget {
  const QuranListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final prem = app.isPrem;
    final order = [for (var i = 1; i <= 114; i++) i];
    if (!prem) {
      order.sort((a, b) {
        final la = a < 78 ? 1 : 0;
        final lb = b < 78 ? 1 : 0;
        return la != lb ? la - lb : a - b;
      });
    }
    final juzOrder = [for (var i = 1; i <= 30; i++) prem ? i : 31 - i];
    final bm = [...app.bookmarks]..sort((a, b) => ((b['t'] ?? 0) as num).compareTo((a['t'] ?? 0) as num));

    Widget note() => prem
        ? const SizedBox.shrink()
        : const SoftCard(color: kSoft, child: Text('Versi gratis: Juz 30 (surah 78–114). Juz lain terbuka di Premium.', style: TextStyle(color: kGreenDark)));

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('📖 Al-Quran'),
          bottom: TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: const Color(0xFFBFE3D9),
            indicatorColor: kGold,
            tabs: [const Tab(text: 'Per surah'), const Tab(text: 'Per juz'), Tab(text: bm.isEmpty ? '🔖 Penanda' : '🔖 Penanda (${bm.length})')],
          ),
        ),
        body: TabBarView(children: [
          // per surah
          ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: order.length + 1,
            itemBuilder: (ctx, i) {
              if (i == 0) return note();
              final s = QuranData.surah(order[i - 1]);
              final lk = app.lockedSurah(s.id);
              return Opacity(
                opacity: lk ? 0.55 : 1,
                child: SoftCard(
                  onTap: () => openReader(context, 's', s.id),
                  child: Row(children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(12)),
                      child: Text(lk ? '🔒' : '${s.id}', style: const TextStyle(color: kGreen, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(lk ? '${s.id}. ${s.name}' : s.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        Text('${s.meaning} · ${s.ayat.length} ayat', style: const TextStyle(color: Colors.black54, fontSize: 13)),
                      ]),
                    ),
                    Text(s.nameAr, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 24, color: kGreen)),
                  ]),
                ),
              );
            },
          ),
          // per juz
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              note(),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.15,
                children: [
                  for (final j in juzOrder)
                    Opacity(
                      opacity: app.lockedJuz(j) ? 0.55 : 1,
                      child: Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => openReader(context, 'j', j),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            const Text('Juz', style: TextStyle(color: Colors.black45, fontSize: 11, fontWeight: FontWeight.w600)),
                            Text(app.lockedJuz(j) ? '$j 🔒' : '$j', style: const TextStyle(color: kGreen, fontSize: 20, fontWeight: FontWeight.w800)),
                            Text(QuranData.surah(QuranData.juzRanges(j).first.s).name,
                                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.black45, fontSize: 11)),
                          ]),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
          // penanda
          bm.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('Belum ada penanda.\nSaat membaca, ketuk sebuah ayat lalu pilih "Tandai ayat ini".', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final b in bm)
                      SoftCard(
                        onTap: () => openReader(context, 's', (b['s'] as num).toInt(), at: (b['n'] as num).toInt()),
                        child: Row(children: [
                          const Text('🔖', style: TextStyle(fontSize: 24)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text('${QuranData.surah((b['s'] as num).toInt()).name} · ayat ${b['n']}', style: const TextStyle(fontWeight: FontWeight.w800)),
                              Text(
                                QuranData.surah((b['s'] as num).toInt()).ayat[(b['n'] as num).toInt() - 1].ar,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 18, color: Colors.black54),
                              ),
                            ]),
                          ),
                          IconButton(
                            tooltip: 'Hapus penanda',
                            icon: const Icon(Icons.close),
                            onPressed: () => app.toggleBookmark((b['s'] as num).toInt(), (b['n'] as num).toInt()),
                          ),
                        ]),
                      ),
                  ],
                ),
        ]),
      ),
    );
  }
}

// ---------- pembaca ----------
enum ReadMode { baca, hint, tutup }

class _Item {
  final JuzRange? head; // judul surah
  final List<int> idx; // indeks ayat di daftar
  const _Item.head(this.head) : idx = const [];
  const _Item.block(this.idx) : head = null;
}

class ReaderScreen extends StatefulWidget {
  final String type; // 's' surah, 'j' juz
  final int id;
  final int? at; // nomor ayat awal (untuk surah)
  const ReaderScreen({super.key, required this.type, required this.id, this.at});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final List<Ayah> _list = [];
  final Map<int, JuzRange> _heads = {};
  List<_Item> _items = [];
  final Map<int, int> _itemOf = {};

  ReadMode _mode = ReadMode.baca;
  bool _arti = false;
  int _hintN = 1;
  final Set<int> _open = {};

  final ItemScrollController _scroll = ItemScrollController();
  final ItemPositionsListener _positions = ItemPositionsListener.create();
  int _initialItem = 0;
  Timer? _lastTimer;

  // murottal
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription<PlayerState>? _sub;
  int? _cur; // indeks ayat yang diputar
  int _start = 0;
  int _count = 0;
  bool _single = false;
  bool _playing = false;
  bool _err = false;
  int _token = 0;

  late AppState _app;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    if (widget.type == 's') {
      final s = QuranData.surah(widget.id);
      _heads[0] = JuzRange(s.id, 1, s.ayat.length);
      _list.addAll(s.ayat);
    } else {
      for (final r in QuranData.juzRanges(widget.id)) {
        _heads[_list.length] = r;
        _list.addAll(QuranData.surah(r.s).ayat.sublist(r.a - 1, r.b));
      }
    }
    _buildItems();
    if (widget.at != null) {
      final i = _list.indexWhere((x) => x.n == widget.at);
      if (i >= 0) _initialItem = _itemOf[i] ?? 0;
    }
    _positions.itemPositions.addListener(_onScroll);
    _sub = _player.playerStateStream.listen((st) {
      if (st.processingState == ProcessingState.completed) _onEnd();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
    _ready = true;
  }

  @override
  void dispose() {
    _lastTimer?.cancel();
    _positions.itemPositions.removeListener(_onScroll);
    _sub?.cancel();
    _player.dispose();
    super.dispose();
  }

  void _buildItems() {
    final items = <_Item>[];
    _itemOf.clear();
    var block = <int>[];
    void flush() {
      if (block.isEmpty) return;
      for (final i in block) {
        _itemOf[i] = items.length;
      }
      items.add(_Item.block(block));
      block = <int>[];
    }

    final size = _arti ? 1 : 5;
    for (var i = 0; i < _list.length; i++) {
      final h = _heads[i];
      if (h != null) {
        flush();
        items.add(_Item.head(h));
      }
      block.add(i);
      if (block.length >= size) flush();
    }
    flush();
    _items = items;
  }

  int _firstVisible() {
    final pos = _positions.itemPositions.value.where((p) => p.itemTrailingEdge > 0.02).toList();
    if (pos.isEmpty) return 0;
    pos.sort((a, b) => a.index.compareTo(b.index));
    for (var k = pos.first.index; k < _items.length; k++) {
      if (_items[k].idx.isNotEmpty) return _items[k].idx.first;
    }
    return 0;
  }

  void _onScroll() {
    _lastTimer?.cancel();
    _lastTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted || !_ready || _playing) return;
      final x = _list[_firstVisible()];
      _app.setLastRead(x.s, x.n);
    });
  }

  void _scrollToAyah(int i) {
    final item = _itemOf[i];
    if (item == null || !_scroll.isAttached) return;
    _scroll.scrollTo(index: item, duration: const Duration(milliseconds: 300), alignment: 0.25);
  }

  void _regroup(VoidCallback change) {
    final first = _firstVisible();
    setState(() {
      change();
      _buildItems();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final item = _itemOf[first];
      if (item != null && _scroll.isAttached) _scroll.jumpTo(index: item);
    });
  }

  // ----- murottal -----
  void _playAt(int i, {bool single = false}) {
    _cur = i;
    _start = i;
    _count = 0;
    _single = single;
    _load();
  }

  Future<void> _load() async {
    final i = _cur;
    if (i == null) return;
    final x = _list[i];
    final tk = ++_token;
    setState(() {
      _err = false;
      _playing = true;
    });
    _scrollToAyah(i);
    _app.setLastRead(x.s, x.n);
    try {
      await _player.setUrl(_app.audioUrl(x.s, x.n));
      if (tk != _token || !mounted) return;
      unawaited(_player.play());
    } catch (_) {
      if (tk != _token || !mounted) return;
      setState(() {
        _err = true;
        _playing = false;
      });
      toast(context, 'Audio tidak bisa dimuat. Murottal butuh internet.');
    }
  }

  void _onEnd() {
    if (!mounted || !_playing || _cur == null) return;
    _count++;
    if (_count < _app.rep) {
      setState(() {});
      _player.seek(Duration.zero).then((_) {
        if (mounted && _playing) unawaited(_player.play());
      });
      return;
    }
    _count = 0;
    if (!_single && _cur! < _list.length - 1) {
      _cur = _cur! + 1;
      _load();
      return;
    }
    if (_app.loop) {
      _cur = _start;
      _load();
      return;
    }
    _player.pause();
    setState(() => _playing = false);
  }

  void _togglePlay() {
    if (_playing) {
      _token++;
      _player.pause();
      setState(() => _playing = false);
    } else if (_cur != null && !_err) {
      _load();
    } else {
      _playAt(_firstVisible());
    }
  }

  void _jump(int d) {
    final base = _cur ?? _firstVisible();
    var i = base + d;
    if (i < 0) i = 0;
    if (i > _list.length - 1) i = _list.length - 1;
    _cur = i;
    _count = 0;
    _single = false;
    _load();
  }

  // ----- interaksi ayat -----
  void _tapText(int i) {
    if (_mode == ReadMode.baca) {
      _sheet(i);
      return;
    }
    setState(() {
      if (!_open.remove(i)) _open.add(i);
    });
  }

  void _sheet(int i) {
    final x = _list[i];
    final has = _app.hasBookmark(x.s, x.n);
    final rep = _app.rep;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: kPaper,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('${QuranData.surah(x.s).name} · ayat ${x.n}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            if (_mode == ReadMode.baca) ...[
              Text(x.ar, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _arStyle.copyWith(fontSize: 25)),
              const SizedBox(height: 6),
              Text(x.tr, textAlign: TextAlign.center, style: const TextStyle(color: Colors.black54, height: 1.4)),
            ] else
              const Text('Mode hafalan: ayat tidak ditampilkan di sini.', textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                _playAt(i);
              },
              child: const Text('▶ Putar mulai ayat ini'),
            ),
            FilledButton.tonal(
              onPressed: () {
                Navigator.pop(ctx);
                _playAt(i, single: true);
              },
              child: Text(rep > 1 ? '🔁 Putar ayat ini saja ($rep×)' : '🔁 Putar ayat ini saja'),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _app.toggleBookmark(x.s, x.n);
                toast(context, has ? 'Penanda dihapus' : '🔖 Ditandai: ${QuranData.surah(x.s).name} ayat ${x.n}');
              },
              child: Text(has ? '✕ Hapus penanda' : '🔖 Tandai ayat ini'),
            ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup')),
          ]),
        ),
      ),
    );
  }

  void _pickQari() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: kPaper,
      builder: (ctx) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(16), children: [
          const Text('Pilih qari', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          for (final q in kQari)
            ListTile(
              leading: const Text('🎙️', style: TextStyle(fontSize: 22)),
              title: Text(q.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(q.note),
              trailing: q.dir == _app.qari.dir ? const Icon(Icons.check_circle, color: kGreen) : null,
              onTap: () {
                Navigator.pop(ctx);
                _app.setValue('qari', q.dir);
                if (_playing) _load();
              },
            ),
          const Text('Audio diputar lewat internet dari everyayah.com.', textAlign: TextAlign.center, style: TextStyle(color: Colors.black45, fontSize: 12)),
        ]),
      ),
    );
  }

  // ----- tampilan -----
  String get _title => widget.type == 's' ? '${widget.id}. ${QuranData.surah(widget.id).name}' : 'Juz ${widget.id}';

  String _status() {
    final i = _cur;
    if (i == null) return 'Ketuk ▶, atau ketuk sebuah ayat.';
    final x = _list[i];
    final rep = _app.rep;
    final icon = _playing ? '🔊' : (_err ? '⚠️' : '⏸');
    final c = _count + 1 > rep ? rep : _count + 1;
    return '$icon ${QuranData.surah(x.s).name} ayat ${x.n}${rep > 1 ? ' · ulang $c/$rep' : ''}${_single ? ' · satu ayat' : ''}${_app.loop ? ' · ∞' : ''}';
  }

  Widget _modeButton(ReadMode m, String label) {
    final sel = _mode == m;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: sel ? kGold : const Color(0x29FFFFFF),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => setState(() {
              _mode = m;
              _open.clear();
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: sel ? const Color(0xFF4A3600) : Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, int k) {
    final it = _items[k];
    final h = it.head;
    if (h != null) {
      final s = QuranData.surah(h.s);
      final whole = h.a == 1 && h.b == s.ayat.length;
      return Column(children: [
        Container(
          margin: const EdgeInsets.only(top: 6, bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(color: kSoft, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFCFE9E1), width: 2)),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${s.id}. ${s.name}', style: const TextStyle(color: kGreenDark, fontWeight: FontWeight.w800, fontSize: 16)),
                Text('${s.meaning} · ${whole ? '${s.ayat.length} ayat' : 'ayat ${h.a}–${h.b}'}', style: const TextStyle(color: Color(0xFF5F8B80), fontSize: 13)),
              ]),
            ),
            Text(s.nameAr, style: const TextStyle(fontFamily: 'AmiriQuran', fontSize: 24, color: kGreenDark)),
          ]),
        ),
        if (h.a == 1 && h.s != 1 && h.s != 9)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(kBismillah, textAlign: TextAlign.center, textDirection: TextDirection.rtl, style: _arStyle.copyWith(color: kGreenDark)),
          ),
      ]);
    }
    return _AyahBlock(
      ayat: [for (final i in it.idx) _list[i]],
      indexes: it.idx,
      mode: _mode,
      hintN: _hintN,
      open: _open,
      playing: _cur,
      showArti: _arti,
      isBookmarked: (a) => _app.hasBookmark(a.s, a.n),
      onTapText: _tapText,
      onTapMarker: _sheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rep = _app.rep;
    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          TextButton(
            onPressed: () => _regroup(() => _arti = !_arti),
            child: Text(_arti ? '✓ Arti' : 'Arti', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(9, 0, 9, 10),
            child: Row(children: [
              _modeButton(ReadMode.baca, '📖 Baca'),
              _modeButton(ReadMode.hint, '💡 Hint'),
              _modeButton(ReadMode.tutup, '🙈 Tutup'),
              if (_mode == ReadMode.hint)
                Padding(
                  padding: const EdgeInsets.only(left: 3),
                  child: Material(
                    color: const Color(0x29FFFFFF),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() {
                        _hintN = _hintN % 3 + 1;
                        _open.clear();
                      }),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                        child: Text('$_hintN kata', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14)),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
      body: Column(children: [
        if (_mode != ReadMode.baca)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Text(
              _mode == ReadMode.hint
                  ? 'Hanya kata depan yang tampil. Lanjutkan dari hafalanmu, ketuk ayat untuk mengecek.'
                  : 'Semua ayat ditutup. Baca dari hafalanmu, ketuk ayat untuk mengecek.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kMuted, fontSize: 13),
            ),
          ),
        Expanded(
          child: ScrollablePositionedList.builder(
            itemCount: _items.length,
            itemBuilder: _buildItem,
            itemScrollController: _scroll,
            itemPositionsListener: _positions,
            initialScrollIndex: _initialItem,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 20),
          ),
        ),
        Container(
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: Color(0xFFE8D9A8), width: 3))),
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          child: SafeArea(
            top: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Row(children: [
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: _pickQari,
                    child: Text('🎙️ ${_app.qari.name} ▾', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
                const SizedBox(width: 6),
                FilledButton.tonal(
                  onPressed: () {
                    final next = kReps[(kReps.indexOf(rep) + 1) % kReps.length];
                    _app.setValue('rep', next);
                    if (_count > next - 1) _count = next - 1;
                  },
                  child: Text('🔁 $rep×'),
                ),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  tooltip: 'Ulang terus',
                  isSelected: _app.loop,
                  style: IconButton.styleFrom(backgroundColor: _app.loop ? kGold : null),
                  onPressed: () => _app.setValue('loop', !_app.loop),
                  icon: const Icon(Icons.all_inclusive),
                ),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: Text(_status(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF6B5F3A), fontSize: 13))),
                IconButton(tooltip: 'Ayat sebelumnya', onPressed: () => _jump(-1), icon: const Icon(Icons.skip_previous)),
                IconButton.filled(
                  tooltip: _playing ? 'Jeda' : 'Putar',
                  iconSize: 30,
                  onPressed: _togglePlay,
                  icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                ),
                IconButton(tooltip: 'Ayat berikutnya', onPressed: () => _jump(1), icon: const Icon(Icons.skip_next)),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// Satu paragraf mushaf (beberapa ayat mengalir), atau satu ayat + arti.
class _AyahBlock extends StatefulWidget {
  final List<Ayah> ayat;
  final List<int> indexes;
  final ReadMode mode;
  final int hintN;
  final Set<int> open;
  final int? playing;
  final bool showArti;
  final bool Function(Ayah) isBookmarked;
  final void Function(int) onTapText;
  final void Function(int) onTapMarker;

  const _AyahBlock({
    required this.ayat,
    required this.indexes,
    required this.mode,
    required this.hintN,
    required this.open,
    required this.playing,
    required this.showArti,
    required this.isBookmarked,
    required this.onTapText,
    required this.onTapMarker,
  });

  @override
  State<_AyahBlock> createState() => _AyahBlockState();
}

class _AyahBlockState extends State<_AyahBlock> {
  final List<TapGestureRecognizer> _recs = [];

  TapGestureRecognizer _tap(VoidCallback f) {
    final r = TapGestureRecognizer()..onTap = f;
    _recs.add(r);
    return r;
  }

  void _clear() {
    for (final r in _recs) {
      r.dispose();
    }
    _recs.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clear();
    const hidden = TextStyle(
      color: Colors.transparent,
      decoration: TextDecoration.underline,
      decorationStyle: TextDecorationStyle.dotted,
      decorationColor: kHidden,
      decorationThickness: 2,
    );
    final spans = <InlineSpan>[];
    for (var k = 0; k < widget.ayat.length; k++) {
      final x = widget.ayat[k];
      final i = widget.indexes[k];
      final on = widget.playing == i;
      final bg = on ? kHighlight : null;
      final textTap = _tap(() => widget.onTapText(i));
      final revealed = widget.mode == ReadMode.baca || widget.open.contains(i);
      if (revealed) {
        spans.add(TextSpan(text: x.ar, style: TextStyle(backgroundColor: bg), recognizer: textTap));
      } else if (widget.mode == ReadMode.tutup) {
        spans.add(TextSpan(text: x.ar, style: hidden.copyWith(backgroundColor: bg), recognizer: textTap));
      } else {
        final w = x.ar.split(RegExp(r'\s+'));
        final n = widget.hintN < w.length ? widget.hintN : w.length;
        spans.add(TextSpan(text: w.sublist(0, n).join(' '), style: TextStyle(backgroundColor: bg), recognizer: textTap));
        if (w.length > n) {
          spans.add(TextSpan(text: ' ${w.sublist(n).join(' ')}', style: hidden.copyWith(backgroundColor: bg), recognizer: textTap));
        }
      }
      spans.add(TextSpan(
        text: ' ${widget.isBookmarked(x) ? '🔖' : ''}۝${arDigits(x.n)} ',
        style: TextStyle(color: kGreen, fontSize: 21, backgroundColor: bg),
        recognizer: _tap(() => widget.onTapMarker(i)),
      ));
    }
    final text = Text.rich(
      TextSpan(children: spans),
      textDirection: TextDirection.rtl,
      textAlign: widget.showArti ? TextAlign.right : TextAlign.justify,
      style: _arStyle,
    );
    if (!widget.showArti) return Padding(padding: const EdgeInsets.only(bottom: 4), child: text);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        text,
        Text(widget.ayat.first.tr, style: const TextStyle(color: Color(0xFF5A5A5A), fontSize: 15, height: 1.5)),
      ]),
    );
  }
}
