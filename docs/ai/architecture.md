# KanaKey Technical Architecture & Protocol Specifications

## 1. Platform & Runtime Context
* **Target Device:** Meta Quest 3S (Standalone Meta Horizon OS, Android-based)
* **Application ID / Package Name:** `me.nknighta.kanakey`
* **Framework:** Flutter (Dart) compiled to `android-arm64` APK
* **Windowing Model:** Android 2D Panel App (`android:resizeableActivity="true"`)
  * **Constraint:** Meta Horizon OS does not allow overlaying a secondary 3D Unity/OpenXR application on top of an active immersive VR application (e.g., VRChat). Running as a 2D Panel App allows KanaKey to float alongside immersive apps using Horizon OS multi-windowing.
* **Soft Keyboard Suppression:** `android:windowSoftInputMode="stateAlwaysHidden"` is mandatory in `AndroidManifest.xml` to prevent the Android system IME from obstructing the spatial panel when Bluetooth physical keyboards are active.

## 2. Core Data Flow Pipeline
```text
[Input Sources]
 ├── Bluetooth Physical Keyboard (HardwareKeyboard / Focus.onKeyEvent)
 └── Spatial Hand Tracking / Raycast Pointer (UI Tap / Flick)
          │
          ▼
[Romaji-to-Kana State Machine] (Pure Dart)
  - Handles sokuon (double consonants -> っ), hatsuon (n + consonant -> ん),
    digraphs (kya, sha, etc.), and long vowels (- -> ー).
          │
          ▼
[Kanji Conversion Engine]
  - Primary (Online): Google Japanese Input CGI API
    (`https://www.google.com/transliterate?langpair=ja-Hira|ja&text=<encoded>`)
  - Planned (Offline): Local SKK Dictionary (`SKK-JISYO.L` bundled in `assets/`)
          │
          ▼
[Output Dispatchers]
 ├── Android System Clipboard (`Clipboard.setData`) -> Paste into VRChat world search bars & forms
 └── Local UDP OSC Client (`127.0.0.1:9000`) -> Direct transmission to VRChat overhead chatbox
```

## 3. VRChat OSC Protocol Specification
KanaKey communicates with VRChat locally without external OSC third-party dependencies using Dart's `RawDatagramSocket`.

* **Target Endpoint:** `127.0.0.1` (localhost), UDP Port `9000`
* **Primary Address:** `/chatbox/input`
* **Planned Address:** `/chatbox/typing` (Boolean indicator while user is actively composing text)
* **Binary Packet Layout (OSC 1.0 Standard):**
  1. **Address Pattern:** UTF-8 string `/chatbox/input`, null-terminated and padded with `0x00` to a 4-byte boundary.
  2. **Type Tag String:**
     * `,sT` (padded to 4 bytes) when `sendImmediately == true` (displays text immediately in chatbox).
     * `,sF` (padded to 4 bytes) when `sendImmediately == false` (populates chatbox input field without sending).
     * *Note:* Per OSC specification, boolean `T` and `F` tags carry no data bytes in the argument payload.
  3. **String Argument:** UTF-8 encoded Japanese text, null-terminated and padded with `0x00` to a 4-byte boundary.

## 4. State Variables & Buffer Lifecycle
* `_romajiBuffer` (`String`): Unconverted ASCII characters (e.g., `"ky"`).
* `_hiraganaBuffer` (`String`): Converted kana awaiting Kanji selection (e.g., `"きょう"`).
* `_committedText` (`String`): Confirmed text segments ready for dispatch.
* `_candidates` (`List<String>`): Conversion candidates fetched asynchronously for `_hiraganaBuffer`.
  * **Race Condition Rule:** Always verify `mounted && _hiraganaBuffer == query` after awaiting network/dictionary lookups before calling `setState`.