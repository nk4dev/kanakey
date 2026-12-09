# Development Environment & Troubleshooting Reference

## 1. Quest 3S Device Setup
* **Developer Mode:** Requires a Meta Developer Organization and enabling **Developer Mode** inside the mobile Meta Horizon companion app under *Devices > Quest 3S > Headset Settings*.
* **Installation Location on Headset:** Installed debug/release APKs appear under *App Library > Filter (Top Right): Unknown Sources* as `KanaKey`.
* **Wireless ADB (Recommended when testing USB/Bluetooth peripherals):**
  ```bash
  adb tcpip 5555
  adb shell ip route # Retrieve Quest 3S local IP
  adb connect <QUEST_IP>:5555
  ```

## 2. Build & Toolchain Requirements
* **Android Manifest Requirements:**
  * `<uses-permission android:name="android.permission.INTERNET" />` (Required for both Google CGI API and local UDP socket binding).
  * `android:resizeableActivity="true"` on `.MainActivity`.
* **Android NDK Version:**
  * Gradle may require a specific side-by-side NDK version (e.g., `28.2.13676358`).
  * If automated `sdkmanager` download fails due to Android CLI deprecation warnings, install explicitly via:
    ```bash
    sdkmanager "ndk;28.2.13676358"
    # Or via Android Studio > SDK Manager > SDK Tools > NDK (Side by side)
    ```

## 3. Host OS Specific Notes (Arch Linux & Windows)
* **Arch Linux:**
  * Do not install the `flutter` AUR package if system `dart` exceeds the AUR `PKGBUILD` constraint (e.g., `dart<3.12.0`). Use the official Flutter tarball extracted to `~/development/flutter` or `fvm` (`flutter-bin`).
  * Ensure `android-udev` is installed so `adb devices` does not fail with `no permissions`.
  * `flutter doctor` warnings for Chrome/Web can be disabled permanently via `flutter config --no-enable-web`.
  * Optional PCVR display testing on Arch Linux (Wayland/Hyprland) uses `WiVRn` + `WayVR` (`wayvr-bin`) with headless outputs (`hyprctl output create headless`).
* **Windows:**
  * If `flutter doctor` or `flutter run` hangs silently at startup, terminate lingering `dart.exe`/`git.exe` processes and remove stale lockfiles in `<flutter_sdk>/bin/cache/lockfile` and `flutter.bat.lock`, or delete `flutter_tools.snapshot` to force CLI rebuild.

## 4. Planned Roadmap & Recommended Packages
1. **Input Accuracy:** Integrate `kana_kit` (`pub.dev`) to replace/augment the minimal `RomajiConverter` map with full symbol, small-kana, and katakana support.
2. **Offline Conversion:** Bundle `SKK-JISYO.L` in `assets/` with an indexed Dart prefix-search engine as an offline fallback when Google CGI API is unreachable.
3. **VRChat Typing Indicator:** Send boolean packets to `/chatbox/typing` over UDP `127.0.0.1:9000` while `_romajiBuffer` or `_hiraganaBuffer` is non-empty.
4. **Persistence:** Use `shared_preferences` for user-defined VRChat phrases, kaomoji presets, and layout preferences (`QWERTY` vs. `Tenkey`, auto-collapse toggle).