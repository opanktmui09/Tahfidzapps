#!/usr/bin/env bash
# Dijalankan di dalam emulator-runner: beri izin mikrofon begitu aplikasi benar-benar terpasang, lalu jalankan uji.
set -u
PKG=id.susunayat.susun_ayat
( for i in $(seq 1 300); do
    if adb shell pm list packages 2>/dev/null | tr -d '\r' | grep -qx "package:$PKG"; then
      adb shell pm grant "$PKG" android.permission.RECORD_AUDIO
      if adb shell dumpsys package "$PKG" 2>/dev/null | grep -q "android.permission.RECORD_AUDIO: granted=true"; then
        echo "IZIN MIKROFON DIBERIKAN (terverifikasi)"; break
      fi
    fi
    sleep 1
  done ) &
flutter test integration_test/rekam_test.dart -d emulator-5554 --no-pub
