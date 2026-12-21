#!/usr/bin/env bash
# Dijalankan di dalam emulator-runner: beri izin mikrofon begitu aplikasi benar-benar terpasang, lalu jalankan uji.
set -u
PKG=id.susunayat.susun_ayat
( for i in $(seq 1 1500); do
    if adb shell pm list packages 2>/dev/null | tr -d '\r' | grep -qx "package:$PKG"; then
      adb shell pm grant "$PKG" android.permission.RECORD_AUDIO 2>&1 | head -2
      if adb shell dumpsys package "$PKG" 2>/dev/null | grep -q "RECORD_AUDIO: granted=true"; then
        echo "IZIN MIKROFON DIBERIKAN (terverifikasi, detik ke-$i)"; break
      fi
    fi
    [ $((i % 60)) -eq 0 ] && echo "menunggu aplikasi terpasang… ($i dtk)"
    sleep 1
  done ) &
flutter test integration_test/rekam_test.dart -d emulator-5554 --no-pub
