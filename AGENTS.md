# AGENTS.md

This file provides context, architectural guidelines, and development conventions for AI coding agents working on **KanaKey** (`me.nknighta.kanakey`), a standalone Japanese Input Method (IME) 2D panel application for Meta Quest 3S.

> **Additional AI Context:** Supplementary documentation, design notes, and reference data for AI agents are also located in `docs/ai/`. Always check `docs/ai/` for detailed specifications, UI mock references, or environment-specific notes before making architectural changes.

## 1. Project Overview & Goals

* **App Name:** KanaKey (和風コンセプト / Japanese spatial input panel)

* **Package Name / Application ID:** `me.nknighta.kanakey`

* **Target Platform:** Meta Quest 3S (Meta Horizon OS / Android-based standalone VR headset)

* **Framework:** Flutter (Dart) — Android platform target (`--platforms=android`)

* **Primary Use Case:** Floating alongside immersive VR applications (primarily **VRChat**) via Horizon OS multi-window 2D panels to input Japanese text and send it seamlessly to VRChat.

* **Core Capabilities:**

  1. **Dual Input Support:** Seamless switching between **Hand Tracking / Controller Pinch** (on-screen virtual keyboard) and **Bluetooth Physical Keyboard** (`HardwareKeyboard` / `Focus` key events).

  2. **Auto-Compact Mode:** Automatically collapses the virtual keyboard into a slim "Tanzaku" (strip) bar showing only the text preview, conversion candidates, and action buttons when physical keyboard input is detected.

  3. **Japanese Conversion Pipeline:** Romaji-to-Hiragana state machine + Kanji conversion (currently Google Japanese Input CGI API; planned support for offline `SKK-JISYO.L` dictionary).

  4. **VRChat Integration:**

     * **Clipboard Copy:** Copies committed text to the Android system clipboard (`Clipboard.setData`) for pasting into VRChat world search bars or input fields.

     * **Direct UDP OSC:** Sends packets to `127.0.0.1:9000` at address `/chatbox/input` (`[String text, Boolean sendImmediately]`) to display messages directly in VRChat's overhead chatbox.

## 2. Repository Structure & AI Documentation

* `lib/` — Flutter/Dart application source code (`main.dart` and modular UI/IME components).
* `android/` — Android platform configuration (`AndroidManifest.xml`, Gradle build scripts, `MainActivity.kt`).
* `docs/ai/` — **AI-specific knowledge base & context files** (design specs, architecture decisions, Horizon OS / VRChat integration notes, and reference implementations). Agents should consult this directory when planning features or troubleshooting platform quirks.

## 3. Architecture & Design Constraints

### Horizon OS 2D Panel Constraints

* Meta Horizon OS does **not** allow third-party Unity 3D apps to overlay on top of running VR apps like VRChat. Therefore, this project **must remain a standard Android 2D panel activity** (`android:resizeableActivity="true"`).

* Keep the soft keyboard hidden at the OS level (`android:windowSoftInputMode="stateAlwaysHidden"`) so the system keyboard never obstructs our custom UI.

* Require `android.permission.INTERNET` in `android/app/src/main/AndroidManifest.xml` for both Google CGI API requests and local UDP socket (`127.0.0.1`) OSC transmission.

### UI / UX Guidelines (Spatial & Hand-Tracking Optimization)

* **Minimalist Headerless Layout:** Avoid redundant title bars, app logos, or host IP readouts at the top. Start immediately with the text preview and clear-all (`×`) button.

* **Icon-First Action Labels:** Prefer intuitive symbols/icons (e.g., backspace icon, paper plane for send, checkmark `✓` for commit, `×` for clear) over verbose Japanese text labels on compact buttons.

* **Bottom Control Bar:** Place layout toggles (`QWERTY` / `12-Key Tenkey`), auto-collapse toggles, and full/compact mode switches in the bottom action bar.

* **Hand-Tracking Ergonomics:**

  * Minimum touch target size for virtual keys and candidate chips: **48dp × 48dp** (prefer `52dp–56dp` height).

  * Maintain clear spacing (`4dp–8dp` gaps) between adjacent keys to prevent accidental pinches in VR.

* **Theme:** High-contrast dark theme (`#0A0021` background, `#1A103C` surface) to prevent glare in dark VR worlds while remaining legible in bright environments.

### Focus & Physical Keyboard Handling

* In Flutter, tapping any `Button` steals focus away from the root `Focus` widget, breaking subsequent physical keyboard `KeyEvent` capture.

* **Rule:** Every interactive `onPressed` callback on virtual keys, candidate chips, and toolbar buttons **must** explicitly call `_focusNode.requestFocus()` after performing its action.

* Use `HardwareKeyboard.instance.addHandler` to detect physical key presses and trigger auto-compact mode unless `_manualOverride` is active.

## 4. Tech Stack & Dependencies

* **Language:** Dart (Flutter SDK `stable`)

* **Zero-Dependency Baseline:** The core prototype relies strictly on standard Dart/Flutter libraries (`dart:io`, `dart:convert`, `dart:typed_data`, `flutter/services.dart`) without external pub packages.

* **Approved Optional Packages (for future expansion):**

  * `kana_kit`: Pure Dart Romaji ↔ Hiragana/Katakana conversion if expanding beyond the custom `RomajiConverter`.

  * `osc`: Full OSC protocol support (e.g., `/chatbox/typing` indicator).

  * `shared_preferences`: Persisting user dictionary, preset phrases, and layout preferences.

## 5. Development & Build Commands

### Environment Setup (Arch Linux / Windows)

* Ensure `ANDROID_HOME` points to the Android SDK (`~/Android/Sdk` on Linux, `%LOCALAPPDATA%\Android\Sdk` on Windows) with `platform-tools` and `cmdline-tools/latest/bin` in `PATH`.

* Note on NDK: Pure Dart builds do not require native C++ compilation, though `flutter.ndkVersion` (e.g., `28.2.13676358`) should remain installed via Android SDK Manager to satisfy Gradle defaults.

### Common Commands

```bash
# Check connected Meta Quest 3S via ADB
adb devices
flutter devices

# Enable wireless ADB debugging (useful when testing with USB hubs/keyboards)
adb tcpip 5555
adb connect <QUEST_IP>:5555

# Run in debug mode with Hot Reload on Quest 3S
flutter run

# Build release APK for standalone Quest 3S usage
flutter build apk --release
```

## 6. Coding Conventions & Agent Instructions

1. **Consult `docs/ai/` First:** Review any existing files under `docs/ai/` before introducing new modules or modifying core input/OSC flows, and update relevant docs when making major architectural changes.

2. **Preserve Focus Integrity:** Never introduce new clickable widgets without ensuring `_focusNode.requestFocus()` is restored afterward.

3. **Non-Blocking Network/UDP Calls:** Keep Google CGI API HTTP calls and UDP OSC socket sends asynchronous (`async`/`await`), guarding UI state updates with `if (!mounted) return;` and stale-query checks (`_hiraganaBuffer != query`).

4. **OSC Packet Spec Compliance:** Any custom OSC binary serialization must adhere to the 4-byte null-padded string boundary requirement and VRChat's `/chatbox/input` type tags (`,sT` for immediate send, `,sF` to populate without sending).

5. **Layout Responsiveness:** Ensure widgets gracefully adapt when Horizon OS users resize the 2D panel window dynamically (`Expanded`, `Flexible`, `ListView` with `Axis.horizontal` for candidates).

6. **Testing Changes:** When modifying input logic (`RomajiConverter`, `_handleKeyEvent`), verify both:

   * Sequential physical keystrokes (including sokuon double consonants like `kk -> っk` and `n` handling before consonants).

   * Touch/pinch input switching mid-sentence without losing uncommitted buffers.