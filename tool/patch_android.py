"""Dijalankan sekali oleh CI setelah `flutter create`: izin internet (murottal) dan nama aplikasi."""
import re, pathlib
p = pathlib.Path('android/app/src/main/AndroidManifest.xml')
s = p.read_text(encoding='utf-8')
if 'android.permission.INTERNET' not in s:
    s = s.replace('<application', '<uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
s = re.sub(r'android:label="[^"]*"', 'android:label="Susun Ayat"', s, count=1)
p.write_text(s, encoding='utf-8')
print('AndroidManifest.xml dipatch')
