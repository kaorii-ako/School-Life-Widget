# Building the Installer

## Prerequisites
- Flutter 3.44+ with Windows desktop enabled
- [Inno Setup 6](https://jrsoftware.org/isdl.php) installed

## Steps

```powershell
# 1. Build Flutter release
flutter build windows --release

# 2. Open Inno Setup Compiler, load installer/setup.iss, click Build
#    OR compile from CLI:
iscc installer\setup.iss
```

Output: `installer\output\SchoolLifeWidget-Setup-v1.0.0.exe`

## Before building

1. Replace `YOUR_GOOGLE_CLIENT_ID` and `YOUR_GOOGLE_CLIENT_SECRET` in `lib/core/oauth_service.dart`
   - Create project at console.cloud.google.com
   - Enable: Classroom API, Calendar API, Gmail API
   - Create OAuth credential → Desktop app
   - Add `http://localhost:8765` as authorized redirect URI

2. Add `assets/app_icon.ico` and `assets/tray_icon.ico` (32x32 ICO files)
