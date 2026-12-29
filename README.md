# PAS — Play Store Account Switcher

**By MezieneDZ**

An Xposed / LSPosed / Vector module that lets you pick which logged-in Google account Google Play Store uses for **in-app purchases and billing**, directly on your installed Play Store version — no downgrading required.

## Features

- **Version-independent auto-discovery (`DexScanner`):** Scans the installed Google Play Store (`com.android.vending`) APK DEX files at runtime using stable string anchors and method signatures, caching the discovered mapping per `versionCode`.
- **Dual Xposed API support in one APK:**
  - **Modern `libxposed API 102`** (`META-INF/xposed/*` → `XposedInit`) for Vector 2.2+ / modern LSPosed (Android 8.1–17).
  - **Legacy Xposed API 82–93** (`assets/xposed_init` → `LegacyXposedInit`) for older Android versions and classic LSPosed / EdXposed.
- **GrapheneOS / `gmscompat` friendly:** No Play Store downgrade needed, and no `INTERNET` permission. Selected accounts sync via explicit broadcasts, exported `ContentProvider`, and Play Store local preferences fallback.
- **Minimalist, eye-friendly UI:** Clean layout with instant **Light / Dark / System** theme toggle.
- **5 built-in languages:** العربية (`ar`, RTL), English (`en`), Français (`fr`), Русский (`ru`), Türkçe (`tr`).
- **Built-in diagnostics:** Inspect discovered hooks, framework/API version, scan time, provider state, re-scan on demand, and copy a diagnostic report.

## Details

- **App Name:** `PAS` (Play Store Account Switcher)
- **Package ID:** `io.github.pswitch.ar`
- **Version:** `1.0` (`versionCode 1`)
- **Scope:** `com.android.vending` (Google Play Store)
- **Android:** `5.0+` (`minSdkVersion 21`, `targetSdkVersion 36`)
- **Permissions:** `GET_ACCOUNTS` only (no network access)

## Installation

1. Install the APK (`PAS-v1.0.apk`).
2. Enable **PAS** in **Vector** or **LSPosed** and keep its scope set to **Google Play Store (`com.android.vending`)**.
3. Force-stop or restart Google Play Store once (you can use the **Restart Play Store** button if root is granted, or do it manually from **Play Settings**).
4. Open **PAS**, wait for the status pill to turn **Active**, then tap the Google account you want to use for in-app purchases.

## Project Structure

```text
.
├── build.sh
├── LICENSE
├── README.md
└── module/
    ├── AndroidManifest.xml
    ├── assets/xposed_init
    ├── meta-inf/META-INF/xposed/
    │   ├── java_init.list
    │   ├── module.prop
    │   └── scope.list
    ├── res/
    │   ├── drawable/ic_launcher.png
    │   └── values/
    │       ├── arrays.xml
    │       └── strings.xml
    └── src/io/github/pswitch/ar/
        ├── AccountsCacheReceiver.java
        ├── DexScanner.java
        ├── HookCore.java
        ├── LegacyXposedInit.java
        ├── MainActivity.java
        ├── PlayHelper.java
        ├── Strings.java
        ├── TargetProvider.java
        └── XposedInit.java
```

## Build from Source

No Gradle required. `build.sh` uses `aapt2`, `javac`, `d8`, `zipalign`, and `apksigner` directly from the Android SDK, and automatically downloads the compile-only `libxposed:api:102.0.0` and `de.robv.android.xposed:api:82` jars.

### Requirements
- Java JDK 8+ (tested with OpenJDK 21 targeting Java 8)
- Python 3
- Android SDK (`build-tools` + `platforms`) with `ANDROID_HOME` or `ANDROID_SDK_ROOT` set

### Build
```bash
chmod +x build.sh
ANDROID_HOME=/path/to/android-sdk ./build.sh
```

The signed APK (`v1 + v2 + v3`) will be written to `PAS-v1.0.apk`.

To sign with your own keystore instead of generating a local debug keystore:
```bash
KEYSTORE_PATH=/path/to/release.jks \
KEYSTORE_PASS=your_store_pass \
KEY_PASS=your_key_pass \
KEY_ALIAS=your_alias \
./build.sh
```

## Privacy

Everything runs locally on your device. No data leaves your device, and PAS does not request the `INTERNET` permission.

## Credits & License

- **PAS (Play Store Account Switcher):** **MezieneDZ**
- Inspired by the original [PSwitch (`io.github.ash_iir.pswitch`)](https://github.com/Xposed-Modules-Repo/io.github.ash_iir.pswitch) project.
- Licensed under the **MIT License** — see [LICENSE](LICENSE).

## Disclaimer

Unofficial module, not affiliated with Google. Use only on devices and accounts you own.
