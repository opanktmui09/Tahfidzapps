import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

// ---------- warna ----------
const kGreen = Color(0xFF0E7C66);
const kGreenDark = Color(0xFF0A5C4C);
const kGold = Color(0xFFFFC828);
const kPaper = Color(0xFFFFFAF0);
const kSoft = Color(0xFFE9F5F1);
const kInk = Color(0xFF2B2B2B);
const kLine = Color(0xFFE6DCC4);
const kMuted = Color(0xFF8A7A50);
const kHidden = Color(0xFFCDBF95);
const kHighlight = Color(0xFFFFF3CC);

const kAvatars = [
  '🦁', '🐯', '🐼', '🐰', '🦊', '🐻', '🐨', '🐸', '🐧', '🦄', '🐱', '🐵', '🐥', '🐢', '🐬', '🦋',
  '🐘', '🦒', '🦓', '🐪', '🦉', '🦜', '🐳', '🐙', '🐝', '🐞', '🦕', '🐲',
  '🚀', '⚽', '🏀', '🎨', '🎸', '🚲', '🌈', '⭐', '🌙', '🌻', '🍉', '🍓', '👑', '🎈', '🤖', '🧸',
];
const kBismillah = 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ';

String arDigits(int n) {
  const d = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  return n.toString().split('').map((c) => d[int.parse(c)]).join();
}

// ---------- data Al-Quran ----------
class Ayah {
  final int s;
  final int n;
  final String ar;
  final String tr;
  const Ayah(this.s, this.n, this.ar, this.tr);
}

class Surah {
  final int id;
  final String nameAr;
  final String name;
  final String meaning;
  final List<Ayah> ayat;
  const Surah(this.id, this.nameAr, this.name, this.meaning, this.ayat);
}

class JuzRange {
  final int s;
  final int a;
  final int b;
  const JuzRange(this.s, this.a, this.b);
}

class QuranData {
  static List<Surah> surahs = [];

  /// Awal tiap juz: [surah, ayat].
  static const List<List<int>> juzStart = [
    [1, 1], [2, 142], [2, 253], [3, 93], [4, 24], [4, 148], [5, 83], [6, 111], [7, 88], [8, 41],
    [9, 93], [11, 6], [12, 53], [15, 1], [17, 1], [18, 75], [21, 1], [23, 1], [25, 21], [27, 56],
    [29, 46], [33, 31], [36, 28], [39, 32], [41, 47], [46, 1], [51, 31], [58, 1], [67, 1], [78, 1],
  ];

  static Future<void> load() async {
    final raw = await rootBundle.loadString('assets/quran.json');
    final List<dynamic> data = jsonDecode(raw) as List<dynamic>;
    final out = <Surah>[];
    for (var i = 0; i < data.length; i++) {
      final row = data[i] as List<dynamic>;
      final rows = row[3] as List<dynamic>;
      final ayat = <Ayah>[];
      for (var k = 0; k < rows.length; k++) {
        final pair = rows[k] as List<dynamic>;
        ayat.add(Ayah(i + 1, k + 1, pair[0] as String, pair[1] as String));
      }
      out.add(Surah(i + 1, row[0] as String, row[1] as String, row[2] as String, ayat));
    }
    surahs = out;
  }

  static Surah surah(int id) => surahs[id - 1];

  static List<JuzRange> juzRanges(int j) {
    final s1 = juzStart[j - 1][0];
    final a1 = juzStart[j - 1][1];
    final s2 = j < 30 ? juzStart[j][0] : 115;
    final a2 = j < 30 ? juzStart[j][1] : 1;
    final out = <JuzRange>[];
    final last = s2 > 114 ? 114 : s2;
    for (var s = s1; s <= last; s++) {
      final total = surah(s).ayat.length;
      final a = s == s1 ? a1 : 1;
      var b = total;
      if (s == s2) b = a2 - 1;
      if (b >= a) out.add(JuzRange(s, a, b));
    }
    return out;
  }
}

// ---------- qari ----------
class Qari {
  final String dir;
  final String name;
  final String note;
  const Qari(this.dir, this.name, this.note);
}

const kQari = [
  Qari('Alafasy_128kbps', 'Mishary Alafasy', 'tempo sedang'),
  Qari('Husary_64kbps', 'Mahmud Al-Husary', 'pelan dan jelas, enak untuk belajar'),
  Qari('Minshawy_Murattal_128kbps', 'Al-Minshawi', 'murattal'),
  Qari('Abdul_Basit_Murattal_64kbps', 'Abdul Basit', 'murattal'),
  Qari('Abu_Bakr_Ash-Shaatree_128kbps', 'Abu Bakr Asy-Syatiri', 'murattal'),
  Qari('Hani_Rifai_192kbps', 'Hani Ar-Rifai', 'murattal'),
];
const kReps = [1, 2, 3, 5, 10];

// ---------- state aplikasi (skema sama dengan versi PWA) ----------
class AppState extends ChangeNotifier {
  static const _key = 'susunayat_v1';
  Map<String, dynamic> db = <String, dynamic>{'profiles': <dynamic>[], 'cur': null, 'sound': true};
  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs!.getString(_key);
    if (raw != null) {
      try {
        final m = jsonDecode(raw);
        if (m is Map<String, dynamic>) db.addAll(m);
      } catch (_) {}
    }
    if (db['profiles'] is! List) db['profiles'] = <dynamic>[];
  }

  void save() {
    _prefs?.setString(_key, jsonEncode(db));
    notifyListeners();
  }

  List<dynamic> get profiles => db['profiles'] as List<dynamic>;

  Map<String, dynamic>? get me {
    for (final p in profiles) {
      if (p is Map<String, dynamic> && p['id'] == db['cur']) return p;
    }
    return null;
  }

  // tanggal aplikasi (bisa dimajukan lewat alat uji di Mode Ibu)
  int get dayOffset => (db['dayOffset'] as num?)?.toInt() ?? 0;
  DateTime get now => DateTime.now().add(Duration(days: dayOffset));
  String get today => _fmt(now);
  static String _fmt(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  // paket (simulasi)
  int get trialLeft {
    final t = db['trial'];
    if (t is! String) return 0;
    final start = DateTime.tryParse('${t}T12:00:00');
    if (start == null) return 0;
    final n = DateTime.parse('${today}T12:00:00').difference(start).inDays;
    final left = 14 - n;
    return left < 0 ? 0 : left;
  }

  bool get isPrem => db['prem'] == true || trialLeft > 0;
  int get maxProfiles => isPrem ? 4 : 1;
  bool lockedSurah(int s) => !isPrem && s < 78;
  bool lockedJuz(int j) => !isPrem && j != 30;

  // murottal
  Qari get qari => kQari.firstWhere((q) => q.dir == db['qari'], orElse: () => kQari[0]);
  int get rep => (db['rep'] as num?)?.toInt() ?? 1;
  bool get loop => db['loop'] == true;
  String audioUrl(int s, int n) =>
      'https://everyayah.com/data/${qari.dir}/${s.toString().padLeft(3, '0')}${n.toString().padLeft(3, '0')}.mp3';

  void setValue(String key, dynamic value) {
    db[key] = value;
    save();
  }

  // profil
  bool addProfile(String name, String avatar, {String? photo}) {
    if (profiles.length >= maxProfiles) return false;
    final id = 'p${DateTime.now().millisecondsSinceEpoch}';
    profiles.add(<String, dynamic>{'id': id, 'name': name.trim().isEmpty ? 'Anak' : name.trim(), 'av': avatar, 'photo': photo, 'prog': <String, dynamic>{}});
    db['cur'] = id;
    save();
    return true;
  }

  void deleteProfile(String? id) {
    profiles.removeWhere((p) => p is Map && p['id'] == id);
    if (db['cur'] == id) db['cur'] = null;
    save();
  }

  void selectProfile(String? id) {
    db['cur'] = id;
    save();
  }

  // penanda & terakhir dibaca
  List<dynamic> get bookmarks {
    final p = me;
    if (p == null) return <dynamic>[];
    if (p['bm'] is! List) p['bm'] = <dynamic>[];
    return p['bm'] as List<dynamic>;
  }

  bool hasBookmark(int s, int n) => bookmarks.any((b) => b is Map && b['s'] == s && b['n'] == n);

  void toggleBookmark(int s, int n) {
    final list = bookmarks;
    if (hasBookmark(s, n)) {
      list.removeWhere((b) => b is Map && b['s'] == s && b['n'] == n);
    } else {
      list.add(<String, dynamic>{'s': s, 'n': n, 't': DateTime.now().millisecondsSinceEpoch});
      if (list.length > 100) list.removeAt(0);
    }
    save();
  }

  Map<String, dynamic>? get lastRead {
    final l = me?['last'];
    return l is Map<String, dynamic> ? l : null;
  }

  void setLastRead(int s, int n) {
    final p = me;
    if (p == null) return;
    final l = p['last'];
    if (l is Map && l['s'] == s && l['n'] == n) return;
    p['last'] = <String, dynamic>{'s': s, 'n': n};
    _prefs?.setString(_key, jsonEncode(db)); // tanpa notify: jangan bangun ulang layar saat menggulir
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState super.notifier, required super.child});

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    return scope!.notifier!;
  }
}

// ---------- bantuan UI ----------
Future<void> showLockDialog(BuildContext context, String title) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Text('🔒', style: TextStyle(fontSize: 44)),
      title: Text(title, textAlign: TextAlign.center),
      content: const Text(
        'Juz 30 gratis selamanya. Untuk membukanya, minta Ibu lewat Mode Ibu ya.',
        textAlign: TextAlign.center,
      ),
      actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Oke'))],
      actionsAlignment: MainAxisAlignment.center,
    ),
  );
}

void toast(BuildContext context, String text) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(content: Text(text), behavior: SnackBarBehavior.floating, duration: const Duration(seconds: 3)));
}

class SectionTitle extends StatelessWidget {
  final String text;
  const SectionTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(text.toUpperCase(), style: const TextStyle(color: kMuted, fontWeight: FontWeight.w800, fontSize: 13, letterSpacing: 0.8)),
    );
  }
}

class SoftCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Color color;
  const SoftCard({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(14), this.color = Colors.white});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: const Border(bottom: BorderSide(color: kLine, width: 2)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
