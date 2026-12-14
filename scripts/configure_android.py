import re
import sys
from pathlib import Path

app_dir = Path(sys.argv[1])
app_id = sys.argv[2]
app_label = sys.argv[3]

android_dir = app_dir / "android"
manifest_path = android_dir / "app/src/main/AndroidManifest.xml"

# 1. Update AndroidManifest.xml (App Label + Internet permission)
if manifest_path.exists():
    m = manifest_path.read_text(encoding="utf-8")
    m = re.sub(r'android:label="[^"]*"', f'android:label="{app_label}"', m)
    if "android.permission.INTERNET" not in m:
        m = m.replace("<application", '    <uses-permission android:name="android.permission.INTERNET"/>\n    <application', 1)
    if "cashbox_user" in str(app_dir) and "android.permission.READ_CONTACTS" not in m:
        m = m.replace("<application", '    <uses-permission android:name="android.permission.READ_CONTACTS"/>\n    <application', 1)
    manifest_path.write_text(m, encoding="utf-8")

# 2. Configure Gradle (supports both Kotlin DSL .kts and Groovy .gradle)
settings_kts = android_dir / "settings.gradle.kts"
settings_groovy = android_dir / "settings.gradle"
app_kts = android_dir / "app/build.gradle.kts"
app_groovy = android_dir / "app/build.gradle"

if settings_kts.exists():
    s = settings_kts.read_text(encoding="utf-8")
    if "com.google.gms.google-services" not in s:
        s = s.replace(
            'id("com.android.application")',
            'id("com.google.gms.google-services") version "4.4.2" apply false\n    id("com.android.application")',
            1,
        )
        settings_kts.write_text(s, encoding="utf-8")
elif settings_groovy.exists():
    s = settings_groovy.read_text(encoding="utf-8")
    if "com.google.gms.google-services" not in s:
        s = s.replace(
            'id "com.android.application"',
            'id "com.google.gms.google-services" version "4.4.2" apply false\n    id "com.android.application"',
            1,
        )
        settings_groovy.write_text(s, encoding="utf-8")

if app_kts.exists():
    b = app_kts.read_text(encoding="utf-8")
    if "com.google.gms.google-services" not in b:
        b = b.replace(
            'id("dev.flutter.flutter-gradle-plugin")',
            'id("dev.flutter.flutter-gradle-plugin")\n    id("com.google.gms.google-services")',
            1,
        )
    b = re.sub(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{app_id}"', b)
    b = re.sub(r'minSdk\s*=\s*flutter\.minSdkVersion', 'minSdk = 23', b)
    b = re.sub(r'minSdk\s*=\s*\d+', 'minSdk = 23', b)
    app_kts.write_text(b, encoding="utf-8")
elif app_groovy.exists():
    b = app_groovy.read_text(encoding="utf-8")
    if "com.google.gms.google-services" not in b:
        b = b.replace(
            'id "dev.flutter.flutter-gradle-plugin"',
            'id "dev.flutter.flutter-gradle-plugin"\n    id "com.google.gms.google-services"',
            1,
        )
    b = re.sub(r'applicationId\s*=?\s*"[^"]*"', f'applicationId "{app_id}"', b)
    b = re.sub(r'minSdk\s*=?\s*flutter\.minSdkVersion', 'minSdk 23', b)
    b = re.sub(r'minSdkVersion\s+flutter\.minSdkVersion', 'minSdkVersion 23', b)
    app_groovy.write_text(b, encoding="utf-8")

print(f"Configured Android project in {app_dir} -> {app_id} ({app_label})")
