# KanaKey UI/UX & Dual-Mode Interaction Specification

## 1. Spatial Design Principles (Meta Horizon OS)
* **Color Palette:** High-contrast dark theme (`#0A0021` background, `#1A103C` surface, `#7C4DFF` primary accent) to prevent glare in bright VR worlds while maintaining legibility in dark environments.
* **Hand-Tracking Ergonomics:**
  * Minimum interactive button height: `48dp` to `56dp`.
  * Minimum spacing between adjacent keys: `4dp` to `8dp` to prevent accidental pinch/poke misfires.
  * Action labels (Backspace, Send, Commit, Clear All) must favor universally recognizable icons/symbols over verbose text labels to save horizontal space and improve glanceability.
* **Header Minimalism:** Omit redundant app logos, titles, and static OSC host strings from the top bar so the text preview sits at the very top edge of the floating panel.

## 2. Dual-Mode Layout (Full vs. Compact / "Tanzaku" Mode)
KanaKey dynamically adapts its vertical footprint based on the active input method:

### A. Full Mode (`_isCompactMode == false`)
* **Use Case:** Hand tracking, controller raycast pointing, or manual override.
* **Layout Stack (Top to Bottom):**
  1. **Text Preview & Status Card:** Displays `$_committedText$_hiraganaBuffer$_romajiBuffer▌` and a Clear All (`×`) button.
  2. **Horizontal Candidate Bar:** Scrollable `ListView` (`48dp–52dp` height) with raw hiragana (`FilledButton.tonal`) followed by Kanji candidates (`FilledButton`).
  3. **Software Keyboard Drawer:** Animated (`AnimatedSize`, ~220ms) grid supporting switchable layouts:
     * **PC JIS-style QWERTY Layout:** 5-row or compact 3-row (`qwertyuiop` / `asdfghjkl-` / `zxcvbnm`) layout.
     * **12-Key / Flick-style Tenkey Layout:** Compact Japanese 12-key input (`あ〜わ・ん` + dakuten/handakuten modifier).
  4. **Bottom Action Bar:** Houses Backspace, Commit, Send & Copy (OSC + Clipboard), Layout Switcher (`QWERTY` / `Tenkey`), Auto-Collapse Toggle, and Manual Expand/Collapse Toggle.

### B. Compact Mode (`_isCompactMode == true`)
* **Use Case:** Active typing via a paired Bluetooth physical keyboard.
* **Behavior:** Collapses the software keyboard drawer (`SizedBox.shrink()`) while preserving the Text Preview, Candidate Bar, and Bottom Action Bar.
* **Spatial Ergonomics:** Allows users to drag the bottom edge of the Horizon OS 2D window upward, leaving a narrow horizontal strip ("Tanzaku" style) floating discreetly below their VRChat field of view.

## 3. Input Detection & Focus State Machine
* **Hardware Keyboard Auto-Detection:**
  * Register a global listener via `HardwareKeyboard.instance.addHandler`.
  * Upon receiving a physical `KeyDownEvent`, automatically transition `_isCompactMode = true` unless `_manualOverride == true`.
* **Manual Override Rules:**
  * Tapping the UI keyboard toggle button sets `_manualOverride = !_isCompactMode`, locking the software keyboard open even if a physical keyboard is connected.
  * Pressing physical `Escape` resets `_manualOverride = false` and restores `_isCompactMode = true`.
* **Focus Retention:**
  * Tapping any on-screen Flutter button (`OutlinedButton`, `FilledButton`, `IconButton`) steals focus from the root `Focus` widget.
  * **Strict Requirement:** Every button `onPressed` callback MUST end with `_focusNode.requestFocus()` so subsequent physical keystrokes are never dropped.

## 4. Physical Key Bindings
* `a`–`z`, `-`: Append to Romaji conversion pipeline.
* `Backspace`: Delete from `_romajiBuffer` -> `_hiraganaBuffer` -> `_committedText` (in that priority order).
* `Space`: Commit the first candidate (`_candidates.first`) if candidates exist.
* `Enter`:
  * If `_hiraganaBuffer` is non-empty: Commit raw hiragana as-is.
  * Else if `_committedText` is non-empty: Trigger `sendAndCopy()` (Clipboard + OSC dispatch).
* `Escape`: Clear `_manualOverride` and collapse into Compact Mode.