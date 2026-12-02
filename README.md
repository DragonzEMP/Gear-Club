# Legacy Android Game Preservation & Android 17 Compatibility Patch

**Target Title:** *Gear.Club: True Racing* `v1.26.0` (`com.edengames.GTSpirit`)  
**Tech Stack:** Android (ARM64 / Smali / Dalvik), Unity IL2CPP, PowerShell, ADB (Wireless Debugging), Apktool, Il2CppDumper, Uber-APK-Signer

---

## Overview

This project documents the reverse engineering and compatibility patching of a delisted 2020 Unity mobile racing game (`com.edengames.GTSpirit`) to:
1. Diagnose and resolve a fatal startup crash on modern Android devices (tested on Android 17 / OriginOS, Snapdragon 8 Gen 3).
2. Modify local offline economy logic for preservation purposes.

> [!NOTE]
> **No APK, OBB, or proprietary game binaries are hosted in this repository.**  
> All game files, decompiled assets, and compiled APKs are excluded via [`.gitignore`](.gitignore). See [Requesting Private Build Access](#requesting-private-build-access) below if you would like to request access to the patched build.

---

## Key Technical Achievements

### 1. Android 17 Runtime Compatibility Fix (Smali / JNI)
- **Diagnostics:** Captured wireless `adb logcat` crash traces using [`record_crash.ps1`](record_crash.ps1) (see [`crash_log.txt`](crash_log.txt)) to isolate a `java.lang.NoSuchMethodError` inside Unity's legacy `bitter.jnibridge.JNIBridge$a` dynamic proxy:
  ```text
  FATAL EXCEPTION: main
  Process: com.edengames.GTSpirit
  java.lang.NoSuchMethodError: public default void android.content.ServiceConnection.onServiceConnected(android.content.ComponentName,android.os.IBinder,android.app.IBinderSession)
      at bitter.jnibridge.JNIBridge.invoke(Native Method)
      at bitter.jnibridge.JNIBridge$a.invoke(...)
  ```
- **Root Cause:** Newer Android releases and OEM ROMs introduced a 3-argument default overload of `android.content.ServiceConnection.onServiceConnected(ComponentName, IBinder, IBinderSession)`. The 2020 Unity `JNIBridge` dynamic proxy fails to resolve this newer signature and crashes at launch.
- **Fix:** Decompiled the DEX bytecode with `apktool` and patched `JNIBridge$a.invoke()` in Smali to intercept 3-argument `onServiceConnected` calls, strip the third `IBinderSession` parameter, and forward the call cleanly to the standard 2-argument method signature.

### 2. ARM64 Native Binary Patching (Unity IL2CPP)
- Extracted C# type definitions and method RVAs from `libil2cpp.so` and `global-metadata.dat` using `Il2CppDumper` (configured with `DOTNET_ROLL_FORWARD=Major` on .NET 8).
- Located `GTSWalletProfile.GetCurrency`, `get_GoldCoins`, and `get_DollarCoins` in the dumped metadata.
- Used an automated PowerShell binary patcher to inject ARM64 machine code (`MOVZ`, `FMOV`, `RET`, and `B` branch instructions) returning a constant IEEE 754 float (`16,777,216.0f`) for offline preservation.

### 3. Build & Signing Pipeline
- Reassembled the modified Smali bytecode and patched native `.so` libraries with `apktool`.
- Automated v1/v2/v3 APK zipaligning and signing with `uber-apk-signer`.

---

## Verification Screenshots (Android 17 / Snapdragon 8 Gen 3)

| 1. World Map & Hub | 2. Performance Shop / Garage | 3. Active Race Gameplay |
| :---: | :---: | :---: |
| ![World Map and Hub](screenshots/01-world-map.jpg) | ![Performance Shop Garage](screenshots/02-performance-shop.jpg) | ![Active Race Gameplay](screenshots/03-race-gameplay.jpg) |
| Clean boot past `JNIBridge` crash with patched offline currency (`16,777,216`). | Bugatti Veyron rendered in garage with patched economy active. | Stable 3D race rendering at 277 kph on Android 17. |

---

## Repository Contents

| File | Description |
| :--- | :--- |
| [`README.md`](README.md) | Project documentation and technical breakdown |
| [`screenshots/`](screenshots/) | Verification screenshots captured on Android 17 |
| [`record_crash.ps1`](record_crash.ps1) | PowerShell helper to connect over Wireless ADB, clear logcat, capture error logs (`*:E`), and filter fatal crash signatures |
| [`crash_log.txt`](crash_log.txt) | Captured `logcat` trace showing the `ServiceConnection.onServiceConnected` `NoSuchMethodError` prior to patching |
| [`.gitignore`](.gitignore) | Ensures `.apk`, `.obb`, `.so`, `.dat`, decompiled folders, and local tools are never committed |
| [`.github/ISSUE_TEMPLATE/request-apk-access.md`](.github/ISSUE_TEMPLATE/request-apk-access.md) | Issue template for users requesting private access to the patched build |

---

## Requesting Private Build Access

To respect copyright and control distribution, the compiled APK and OBB files are **not** publicly downloadable from this repository.

If you want to test or obtain the patched APK for personal preservation:
1. Open an issue using the **[Request APK Access](../../issues/new?template=request-apk-access.md)** template, or reach out directly via my portfolio at **https://portfolio-mu-swart-alhbvk5tux.vercel.app**.
2. Share your device/Android version details if you'd like compatibility confirmation.
3. Once approved, I will share a **restricted private link** (e.g., private Google Drive access) directly with you.
