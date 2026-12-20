import 'package:flutter/material.dart';

import 'core.dart';
import 'quran_screens.dart';

// ---------- profil ----------
class ProfilesScreen extends StatelessWidget {
  const ProfilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return Scaffold(
      backgroundColor: kGreen,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 24),
            const Text('📖 Susun Ayat', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Teman murojaah Al-Quran', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFD6F0E8))),
            const SizedBox(height: 24),
            const Text('SIAPA YANG MAIN?', style: TextStyle(color: Color(0xFFD6F0E8), fontWeight: FontWeight.w800, fontSize: 13)),
            const SizedBox(height: 10),
            for (final p in app.profiles)
              if (p is Map<String, dynamic>)
                SoftCard(
                  onTap: () => app.selectProfile(p['id'] as String?),
                  child: Row(children: [
                    Text('${p['av'] ?? '🦁'}', style: const TextStyle(fontSize: 40)),
                    const SizedBox(width: 14),
                    Expanded(child: Text('${p['name'] ?? 'Anak'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                    const Icon(Icons.chevron_right, color: kMuted),
                  ]),
                ),
            SoftCard(
              onTap: () => showAddProfile(context),
              child: const Row(children: [
                Text('➕', style: TextStyle(fontSize: 32)),
                SizedBox(width: 14),
                Expanded(child: Text('Tambah profil', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showAddProfile(BuildContext context) async {
  final app = AppScope.of(context);
  if (app.profiles.length >= app.maxProfiles) {
    toast(context, app.isPrem ? 'Premium Keluarga: sampai 4 anak.' : 'Versi gratis untuk 1 anak. Sampai 4 anak ada di Premium (buka dari Mode Ibu).');
    return;
  }
  final name = TextEditingController();
  var avatar = kAvatars[app.profiles.length % kAvatars.length];
  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: const Text('Profil baru'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: name, maxLength: 16, autofocus: true, decoration: const InputDecoration(labelText: 'Nama anak')),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final a in kAvatars)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setLocal(() => avatar = a),
                    child: Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: a == avatar ? kSoft : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: a == avatar ? kGreen : Colors.transparent, width: 2),
                      ),
                      child: Text(a, style: const TextStyle(fontSize: 28)),
                    ),
                  ),
              ],
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              app.addProfile(name.text, avatar);
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    ),
  );
}

// ---------- PIN Mode Ibu ----------
Future<bool> askPin(BuildContext context) async {
  final app = AppScope.of(context);
  final creating = app.db['pin'] == null;
  final ctrl = TextEditingController();
  String? error;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        title: Text(creating ? 'Buat PIN 4 angka untuk Mode Ibu' : 'Masukkan PIN Mode Ibu'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          obscureText: true,
          maxLength: 4,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'PIN', errorText: error),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          FilledButton(
            onPressed: () {
              final v = ctrl.text.trim();
              if (v.length != 4 || int.tryParse(v) == null) {
                setLocal(() => error = 'PIN harus 4 angka');
                return;
              }
              if (creating) {
                app.setValue('pin', v);
                Navigator.pop(ctx, true);
              } else if (v == app.db['pin']) {
                Navigator.pop(ctx, true);
              } else {
                setLocal(() => error = 'PIN salah');
              }
            },
            child: const Text('Masuk'),
          ),
        ],
      ),
    ),
  );
  return ok == true;
}

// ---------- beranda ----------
class BerandaScreen extends StatelessWidget {
  final void Function(int) onOpenTab;
  const BerandaScreen({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.me!;
    final last = app.lastRead;
    return Scaffold(
      appBar: AppBar(title: Text('${p['av'] ?? ''} ${p['name'] ?? ''}')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (last != null)
            SoftCard(
              color: kGreen,
              onTap: () => openReader(context, 's', (last['s'] as num).toInt(), at: (last['n'] as num).toInt()),
              child: Row(children: [
                const Text('📖', style: TextStyle(fontSize: 32)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Lanjutkan membaca', style: TextStyle(color: Color(0xFFD6F0E8), fontSize: 13)),
                    Text('${QuranData.surah((last['s'] as num).toInt()).name} · ayat ${last['n']}',
                        style: const TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
                  ]),
                ),
                const Icon(Icons.play_arrow, color: Colors.white),
              ]),
            ),
          SoftCard(
            onTap: () => onOpenTab(1),
            child: const Row(children: [
              Text('📖', style: TextStyle(fontSize: 36)),
              SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Al-Quran', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  Text('Baca, murottal, penanda, mode hafalan', style: TextStyle(color: Colors.black54)),
                ]),
              ),
            ]),
          ),
          const SoftCard(
            color: kSoft,
            child: Text(
              'Versi Flutter tahap 1. Misi harian, Hafalanku, game, Kebun Hafalan, dan lencana menyusul di tahap berikutnya.',
              style: TextStyle(color: kGreenDark, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- main (tahap 2) ----------
class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🎮 Main & Murojaah')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('Tujuh game murojaah dan Kebun Hafalan menyusul di tahap 2.', textAlign: TextAlign.center, style: TextStyle(color: kMuted, fontSize: 16)),
        ),
      ),
    );
  }
}

// ---------- mode ibu (dasar) ----------
class IbuScreen extends StatelessWidget {
  const IbuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final tl = app.trialLeft;
    final prem = app.db['prem'] == true;
    final status = prem ? '👑 Premium Keluarga aktif' : (tl > 0 ? '🎁 Masa coba Premium · sisa $tl hari' : 'Paket Gratis');
    return Scaffold(
      appBar: AppBar(title: const Text('👩 Mode Ibu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SoftCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(status, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                app.isPrem ? '30 juz terbuka dan sampai 4 anak.' : 'Juz 30 gratis selamanya, 1 anak. Juz lain terbuka di Premium (Rp 9.900/bulan atau Rp 99.000/tahun).',
                style: const TextStyle(color: Colors.black54, height: 1.4),
              ),
              const SizedBox(height: 10),
              const Text('Simulasi: tidak ada pembayaran di versi uji ini.', style: TextStyle(color: kMuted, fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                if (!prem && app.db['trial'] == null)
                  FilledButton.tonal(onPressed: () => app.setValue('trial', app.today), child: const Text('Coba gratis 14 hari')),
                if (!prem) FilledButton(onPressed: () => app.setValue('prem', true), child: const Text('Aktifkan Premium (simulasi)')),
                if (prem) OutlinedButton(onPressed: () => app.setValue('prem', false), child: const Text('Kembali ke Gratis')),
                if (!prem && app.db['trial'] != null)
                  OutlinedButton(onPressed: () => app.setValue('trial', null), child: const Text('Ulangi masa coba (tes)')),
              ]),
            ]),
          ),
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
          const SoftCard(
            color: kSoft,
            child: Text('Laporan, rekaman, setoran, dan kartu capaian menyusul di tahap 3.', style: TextStyle(color: kGreenDark)),
          ),
        ],
      ),
    );
  }
}

// ---------- setelan ----------
class SetelanScreen extends StatelessWidget {
  final void Function(int) onOpenTab;
  const SetelanScreen({super.key, required this.onOpenTab});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = app.me!;
    return Scaffold(
      appBar: AppBar(title: const Text('⚙️ Setelan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SectionTitle('Profil'),
          SoftCard(
            child: Row(children: [
              Text('${p['av'] ?? ''}', style: const TextStyle(fontSize: 36)),
              const SizedBox(width: 12),
              Expanded(child: Text('${p['name'] ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
            ]),
          ),
          SoftCard(
            onTap: () => app.selectProfile(null),
            child: const Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Ganti anak', style: TextStyle(fontWeight: FontWeight.w800)),
                  Text('Pilih atau tambah profil', style: TextStyle(color: Colors.black54)),
                ]),
              ),
              Icon(Icons.chevron_right, color: kMuted),
            ]),
          ),
          const SectionTitle('Murottal'),
          for (final q in kQari)
            SoftCard(
              onTap: () => app.setValue('qari', q.dir),
              child: Row(children: [
                const Text('🎙️', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(q.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(q.note, style: const TextStyle(color: Colors.black54)),
                  ]),
                ),
                if (q.dir == app.qari.dir) const Icon(Icons.check_circle, color: kGreen),
              ]),
            ),
          const Padding(padding: EdgeInsets.fromLTRB(4, 6, 4, 8), child: Text('Ulang tiap ayat', style: TextStyle(color: kMuted))),
          Wrap(spacing: 8, children: [
            for (final n in kReps)
              ChoiceChip(label: Text('$n×'), selected: app.rep == n, onSelected: (_) => app.setValue('rep', n)),
          ]),
          const SizedBox(height: 10),
          SoftCard(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              value: app.loop,
              onChanged: (v) => app.setValue('loop', v),
              title: const Text('Ulang terus', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('Setelah selesai, mulai lagi dari ayat awal'),
            ),
          ),
          const SectionTitle('Orang tua'),
          SoftCard(
            onTap: () => onOpenTab(3),
            child: const Row(children: [
              Text('👩', style: TextStyle(fontSize: 26)),
              SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Mode Ibu', style: TextStyle(fontWeight: FontWeight.w800)),
                  Text('Paket Premium, PIN, dan alat uji (pakai PIN)', style: TextStyle(color: Colors.black54)),
                ]),
              ),
              Icon(Icons.chevron_right, color: kMuted),
            ]),
          ),
          const SizedBox(height: 12),
          const Text('Susun Ayat · versi Flutter tahap 1 (uji coba)', textAlign: TextAlign.center, style: TextStyle(color: Colors.black45, fontSize: 12)),
        ],
      ),
    );
  }
}
