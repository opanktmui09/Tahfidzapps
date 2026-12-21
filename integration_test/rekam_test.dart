import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:susun_ayat/core.dart';
import 'package:susun_ayat/hafalan_screens.dart';
import 'package:susun_ayat/logic.dart';

/// Uji di emulator: rekam saat murojaah menghasilkan berkas audio yang bisa diputar,
/// dan rekamannya tercatat untuk Mode Ibu.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('rekam murojaah menghasilkan berkas yang bisa diputar', (tester) async {
    final app = AppState();
    await app.load();
    await QuranData.load();
    app.db['profiles'] = <dynamic>[];
    app.db['voice'] = false; // langsung mode "Rekam & nilai"
    app.db['recOn'] = true;
    app.addProfile('Uji', '🦁');
    toggleHafalan(app, app.me!, 114, 1, 6);

    // beri waktu skrip CI memberi izin mikrofon lewat adb
    await Future<void>.delayed(const Duration(seconds: 20));

    await tester.pumpWidget(AppScope(notifier: app, child: const MaterialApp(home: MurojaahScreen(queue: ['114:1-6']))));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('rec')));
    for (var i = 0; i < 20 && find.textContaining('Berhenti merekam').evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump();
    }
    for (final w in find.byType(SnackBar).evaluate()) {
      // ignore: avoid_print
      print('SNACKBAR: ${((w.widget as SnackBar).content as Text).data}');
    }
    expect(find.textContaining('Berhenti merekam'), findsOneWidget, reason: 'perekaman harus sudah mulai');

    await tester.runAsync(() => Future<void>.delayed(const Duration(seconds: 4)));
    await tester.pump();
    await tester.tap(find.byKey(const Key('rec')));
    for (var i = 0; i < 20 && find.byKey(const Key('playback')).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      await tester.pump();
    }
    for (final w in find.byType(SnackBar).evaluate()) {
      // ignore: avoid_print
      print('SNACKBAR: ${((w.widget as SnackBar).content as Text).data}');
    }
    expect(find.byKey(const Key('playback')), findsOneWidget, reason: 'tombol Dengar muncul setelah rekaman tersimpan');

    await tester.tap(find.byKey(const Key('reveal')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('✓ Semua lancar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan penilaian'));
    await tester.pumpAndSettle();

    final recs = recsOf(app.me!);
    expect(recs, isNotEmpty);
    final path = (recs.first as Map)['path'] as String?;
    expect(path, isNotNull, reason: 'riwayat sesi harus menyimpan path rekaman');
    final f = File(path!);
    expect(f.existsSync(), isTrue);
    final size = f.lengthSync();
    // ignore: avoid_print
    print('REKAMAN: $path ($size byte)');
    expect(size, greaterThan(1000));

    final dur = await tester.runAsync(() async {
      final p = AudioPlayer();
      final d = await p.setFilePath(path);
      await p.dispose();
      return d;
    });
    // ignore: avoid_print
    print('DURASI: $dur');
    expect(dur, isNotNull);
    expect(dur!.inMilliseconds, greaterThan(2000));
  });
}
