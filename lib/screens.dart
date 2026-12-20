import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import 'core.dart';

// ---------- profil ----------
class ProfileAvatar extends StatelessWidget {
  final Map<String, dynamic> p;
  final double size;
  const ProfileAvatar(this.p, {super.key, this.size = 40});

  @override
  Widget build(BuildContext context) => AvatarView(emoji: '${p['av'] ?? '🦁'}', photo: p['photo'] as String?, size: size);
}

class AvatarView extends StatelessWidget {
  final String emoji;
  final String? photo;
  final double size;
  const AvatarView({super.key, required this.emoji, this.photo, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final path = photo;
    if (path != null && path.isNotEmpty) {
      final f = File(path);
      if (f.existsSync()) return ClipOval(child: Image.file(f, width: size, height: size, fit: BoxFit.cover));
    }
    return SizedBox(width: size, height: size, child: FittedBox(child: Text(emoji)));
  }
}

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
                    ProfileAvatar(p, size: 52),
                    const SizedBox(width: 14),
                    Expanded(child: Text('${p['name'] ?? 'Anak'}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                    IconButton(tooltip: 'Ubah profil', icon: const Icon(Icons.edit, color: kMuted), onPressed: () => openProfileEditor(context, profile: p)),
                  ]),
                ),
            SoftCard(
              onTap: () => openProfileEditor(context),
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

void openProfileEditor(BuildContext context, {Map<String, dynamic>? profile}) {
  final app = AppScope.of(context);
  if (profile == null && app.profiles.length >= app.maxProfiles) {
    toast(context, app.isPrem ? 'Premium Keluarga: sampai 4 anak.' : 'Versi gratis untuk 1 anak. Sampai 4 anak ada di Premium (buka dari Mode Ibu).');
    return;
  }
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ProfileEditorScreen(profile: profile)));
}

class ProfileEditorScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;
  const ProfileEditorScreen({super.key, this.profile});

  @override
  State<ProfileEditorScreen> createState() => _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends State<ProfileEditorScreen> {
  late final TextEditingController _name;
  late String _avatar;
  String? _photo;
  bool _sureDelete = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _name = TextEditingController(text: p == null ? '' : '${p['name'] ?? ''}');
    _avatar = p == null ? kAvatars[DateTime.now().millisecond % kAvatars.length] : '${p['av'] ?? kAvatars[0]}';
    _photo = p?['photo'] as String?;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final x = await ImagePicker().pickImage(source: source, maxWidth: 600, maxHeight: 600, imageQuality: 85);
      if (x != null) {
        final dir = await getApplicationDocumentsDirectory();
        final path = '${dir.path}/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
        await File(x.path).copy(path);
        if (mounted) setState(() => _photo = path);
      }
    } catch (_) {
      if (mounted) toast(context, 'Foto tidak bisa diambil. Coba lagi atau pakai avatar.');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _save() {
    final app = AppScope.of(context);
    final name = _name.text.trim().isEmpty ? 'Anak' : _name.text.trim();
    final p = widget.profile;
    if (p == null) {
      app.addProfile(name, _avatar, photo: _photo);
    } else {
      p['name'] = name;
      p['av'] = _avatar;
      p['photo'] = _photo;
      app.save();
    }
    Navigator.pop(context);
  }

  void _delete() {
    if (!_sureDelete) {
      setState(() => _sureDelete = true);
      return;
    }
    final app = AppScope.of(context);
    final p = widget.profile!;
    Navigator.pop(context);
    app.deleteProfile(p['id'] as String?);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.profile == null ? 'Profil baru' : 'Ubah profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: kGold, width: 4)),
              child: AvatarView(emoji: _avatar, photo: _photo, size: 110),
            ),
          ),
          const SizedBox(height: 14),
          TextField(controller: _name, maxLength: 16, decoration: const InputDecoration(labelText: 'Nama anak', border: OutlineInputBorder(), filled: true, fillColor: Colors.white)),
          const SectionTitle('Foto sendiri'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.tonal(onPressed: _busy ? null : () => _pick(ImageSource.camera), child: const Text('📷 Kamera')),
            FilledButton.tonal(onPressed: _busy ? null : () => _pick(ImageSource.gallery), child: const Text('🖼️ Galeri')),
            if (_photo != null) OutlinedButton(onPressed: () => setState(() => _photo = null), child: const Text('Hapus foto')),
          ]),
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('Foto hanya disimpan di HP ini, tidak dikirim ke mana pun.', style: TextStyle(color: kMuted, fontSize: 12)),
          ),
          const SectionTitle('Atau pilih avatar'),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final a in kAvatars)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setState(() {
                    _avatar = a;
                    _photo = null;
                  }),
                  child: Container(
                    width: 50,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: (a == _avatar && _photo == null) ? kSoft : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: (a == _avatar && _photo == null) ? kGreen : Colors.transparent, width: 2),
                    ),
                    child: Text(a, style: const TextStyle(fontSize: 28)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _save, child: const Text('Simpan')),
          if (widget.profile != null)
            TextButton(
              onPressed: _delete,
              child: Text(_sureDelete ? 'Yakin? Ketuk lagi untuk hapus' : 'Hapus profil', style: const TextStyle(color: Color(0xFFE5484D))),
            ),
        ],
      ),
    );
  }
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
              ProfileAvatar(p, size: 48),
              const SizedBox(width: 12),
              Expanded(child: Text('${p['name'] ?? ''}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
              FilledButton.tonal(onPressed: () => openProfileEditor(context, profile: p), child: const Text('Ubah')),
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
          const Text('Susun Ayat · versi Flutter tahap 2 (uji coba)', textAlign: TextAlign.center, style: TextStyle(color: Colors.black45, fontSize: 12)),
        ],
      ),
    );
  }
}
