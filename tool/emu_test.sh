#!/usr/bin/env bash
# Dijalankan di dalam emulator-runner: beri izin mikrofon begitu aplikasi terpasang, lalu jalankan uji.
set -u
( for i in $(seq 1 150); do
    if adb shell pm grant id.susunayat.susun_ayat android.permission.RECORD_AUDIO 2>/dev/null; then echo "IZIN MIKROFON DIBERIKAN"; break; fi
    sleep 2
  done ) &
flutter test integration_test/rekam_test.dart -d emulator-5554 --no-pub
