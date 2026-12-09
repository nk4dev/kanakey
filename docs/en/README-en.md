# KanaKey

**KanaKey** (`me.nknighta.kanakey`) is a lightweight, standalone Japanese Input Method (IME) 2D panel application designed for **Meta Quest 3S** (Meta Horizon OS). Built with Flutter, it floats seamlessly alongside immersive VR applications such as **VRChat**, enabling smooth Japanese text input via both **Hand Tracking / Controller Pinch** and **Bluetooth Physical Keyboards**.

## Key Features

* **Dual Input Modes (Hand Tracking & Physical Keyboard):**
  * **Virtual Keyboard:** Large, spatial-friendly touch targets (`48dp–56dp` height) with support for both **QWERTY** and **12-Key (Tenkey)** layouts.
  * **Auto-Compact "Tanzaku" Mode:** Automatically detects physical Bluetooth keyboard typing and collapses the virtual keyboard into a slim floating candidate bar so your VR field of view remains unobstructed.
* **Japanese Romaji-to-Kanji Conversion:**
  * Built-in Romaji-to-Hiragana state machine (supporting sokuon, nasal `n`, and digraphs) paired with real-time Kanji conversion candidates via the Google Japanese Input CGI API.
* **Direct VRChat Integration:**
  * **UDP OSC Chatbox Transmission:** Sends committed text directly to VRChat's overhead chatbox (`127.0.0.1:9000` `/chatbox/input`) with zero external dependencies.
  * **Automatic Clipboard Copy:** Simultaneously copies text to the Android system clipboard for quick pasting into VRChat world search bars and text fields.
* **Zero-Dependency Core:** Built purely with standard Dart/Flutter libraries (`dart:io`, `dart:convert`, `dart:typed_data`) for fast builds and minimal APK footprint.

## Requirements

* **Headset:** Meta Quest 3S (or compatible Meta Quest device running Horizon OS) with **Developer Mode** enabled.
* **Development Environment:**
  * Flutter SDK (`stable` channel)
  * Android SDK (`platform-tools` / `adb` and `cmdline-tools`)
  * USB-C cable or Wireless ADB connection on the same local network

## Setup & Installation

### 1. Enable Developer Mode on Meta Quest 3S
1. Create a developer organization on the [Meta Horizon Developer Dashboard](https://developer.oculus.com/manage/organizations/create/).
2. Open the **Meta Horizon** mobile app, navigate to **Menu > Devices > Quest 3S > Headset Settings > Developer Mode**, and toggle it **On**.
3. Reboot your Quest 3S.

### 2. Clone & Build
```bash
# Clone the repository
git clone https://github.com/nknighta/kanakey.git
cd kanakey

# Verify Quest 3S connection via ADB
adb devices
flutter devices

# Build and launch in release mode on Quest 3S
flutter run --release
```

*(Optional)* To build a standalone APK for sideloading:
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk
```

## Usage with VRChat

1. Launch **VRChat** on your Meta Quest 3S.
2. Open the VRChat Action Menu and enable OSC: **Options > OSC > Enabled**.
3. Press the **Meta button** to open the Universal Menu, go to **App Library > Unknown Sources**, and launch **KanaKey**.
4. Position the KanaKey 2D panel beside or below your VRChat window.
5. Type using hand-tracking pinch gestures or a connected Bluetooth keyboard, select a Kanji candidate, and tap the **Send** icon:
   * Your message appears immediately in VRChat's overhead chatbox via OSC.
   * The text is also copied to your clipboard so you can paste it into in-game search fields.

## Project Structure

* `lib/` — Flutter/Dart source code (UI panels, Romaji state machine, Google IME API client, and UDP OSC packet builder).
* `android/` — Android platform configuration (`AndroidManifest.xml` configured with `resizeableActivity="true"` and `INTERNET` permission).
* `docs/ai/` — Architecture notes, UI mockups, and context documentation for AI-assisted development.
* `AGENTS.md` — Guidelines and conventions for AI coding agents working on this codebase.

## Roadmap

* [ ] Offline Kanji conversion support using `SKK-JISYO.L` dictionary assets
* [ ] VRChat typing indicator (`/chatbox/typing`) OSC packets while composing
* [ ] User dictionary and customizable quick-phrase presets via `shared_preferences`
* [ ] Flick gesture support for the 12-Key Tenkey layout

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.
