/// Result of feeding a character into [RomajiConverter].
class RomajiResult {
  const RomajiResult({
    required this.hiragana,
    required this.remainingRomaji,
  });

  /// Newly produced hiragana/punctuation string (empty if still buffering).
  final String hiragana;

  /// Remaining unconverted ASCII romaji buffer.
  final String remainingRomaji;
}

/// Pure Dart Romaji-to-Hiragana state machine supporting Hepburn and Kunrei-shiki.
class RomajiConverter {
  RomajiConverter._();

  static const Map<String, String> _table = {
    // Vowels
    'a': 'あ',
    'i': 'い',
    'u': 'う',
    'e': 'え',
    'o': 'お',

    // K-row
    'ka': 'か',
    'ki': 'き',
    'ku': 'く',
    'ke': 'け',
    'ko': 'こ',
    'kya': 'きゃ',
    'kyi': 'きぃ',
    'kyu': 'きゅ',
    'kye': 'きぇ',
    'kyo': 'きょ',
    'kwa': 'くぁ',

    // S-row
    'sa': 'さ',
    'si': 'し',
    'shi': 'し',
    'su': 'す',
    'se': 'せ',
    'so': 'そ',
    'sya': 'しゃ',
    'syi': 'しぃ',
    'syu': 'しゅ',
    'sye': 'しぇ',
    'syo': 'しょ',
    'sha': 'しゃ',
    'shu': 'しゅ',
    'she': 'しぇ',
    'sho': 'しょ',

    // T-row
    'ta': 'た',
    'ti': 'ち',
    'chi': 'ち',
    'tu': 'つ',
    'tsu': 'つ',
    'te': 'て',
    'to': 'と',
    'tya': 'ちゃ',
    'tyi': 'ちぃ',
    'tyu': 'ちゅ',
    'tye': 'ちぇ',
    'tyo': 'ちょ',
    'cha': 'ちゃ',
    'chu': 'ちゅ',
    'che': 'ちぇ',
    'cho': 'ちょ',
    'tha': 'てゃ',
    'thi': 'てぃ',
    'thu': 'てゅ',
    'the': 'てぇ',
    'tho': 'てょ',
    'tsa': 'つぁ',
    'tsi': 'つぃ',
    'tse': 'つぇ',
    'tso': 'つぉ',

    // N-row
    'na': 'な',
    'ni': 'に',
    'nu': 'ぬ',
    'ne': 'ね',
    'no': 'の',
    'nya': 'にゃ',
    'nyi': 'にぃ',
    'nyu': 'にゅ',
    'nye': 'にぇ',
    'nyo': 'にょ',
    'nn': 'ん',
    "n'": 'ん',

    // H-row
    'ha': 'は',
    'hi': 'ひ',
    'hu': 'ふ',
    'fu': 'ふ',
    'he': 'へ',
    'ho': 'ほ',
    'hya': 'ひゃ',
    'hyi': 'ひぃ',
    'hyu': 'ひゅ',
    'hye': 'ひぇ',
    'hyo': 'ひょ',
    'fa': 'ふぁ',
    'fi': 'ふぃ',
    'fe': 'ふぇ',
    'fo': 'ふぉ',

    // M-row
    'ma': 'ま',
    'mi': 'み',
    'mu': 'む',
    'me': 'め',
    'mo': 'も',
    'mya': 'みゃ',
    'myi': 'みぃ',
    'myu': 'みゅ',
    'mye': 'みぇ',
    'myo': 'みょ',

    // Y-row
    'ya': 'や',
    'yi': 'い',
    'yu': 'ゆ',
    'ye': 'いぇ',
    'yo': 'よ',

    // R-row
    'ra': 'ら',
    'ri': 'り',
    'ru': 'る',
    're': 'れ',
    'ro': 'ろ',
    'rya': 'りゃ',
    'ryi': 'りぃ',
    'ryu': 'りゅ',
    'rye': 'りぇ',
    'ryo': 'りょ',

    // W-row
    'wa': 'わ',
    'wi': 'うぃ',
    'we': 'うぇ',
    'wo': 'を',
    'wha': 'うぁ',
    'whi': 'うぃ',
    'whu': 'う',
    'whe': 'うぇ',
    'who': 'うぉ',

    // G-row
    'ga': 'が',
    'gi': 'ぎ',
    'gu': 'ぐ',
    'ge': 'げ',
    'go': 'ご',
    'gya': 'ぎゃ',
    'gyi': 'ぎぃ',
    'gyu': 'ぎゅ',
    'gye': 'ぎぇ',
    'gyo': 'ぎょ',
    'gwa': 'ぐぁ',

    // Z-row / J-row
    'za': 'ざ',
    'zi': 'じ',
    'ji': 'じ',
    'zu': 'ず',
    'ze': 'ぜ',
    'zo': 'ぞ',
    'zya': 'じゃ',
    'zyi': 'じぃ',
    'zyu': 'じゅ',
    'zye': 'じぇ',
    'zyo': 'じょ',
    'ja': 'じゃ',
    'ju': 'じゅ',
    'je': 'じぇ',
    'jo': 'じょ',
    'jya': 'じゃ',
    'jyi': 'じぃ',
    'jyu': 'じゅ',
    'jye': 'じぇ',
    'jyo': 'じょ',

    // D-row
    'da': 'だ',
    'di': 'ぢ',
    'du': 'づ',
    'de': 'で',
    'do': 'ど',
    'dya': 'ぢゃ',
    'dyi': 'ぢぃ',
    'dyu': 'ぢゅ',
    'dye': 'ぢぇ',
    'dyo': 'ぢょ',
    'dha': 'でゃ',
    'dhi': 'でぃ',
    'dhu': 'でゅ',
    'dhe': 'でぇ',
    'dho': 'でょ',

    // B-row
    'ba': 'ば',
    'bi': 'び',
    'bu': 'ぶ',
    'be': 'べ',
    'bo': 'ぼ',
    'bya': 'びゃ',
    'byi': 'びぃ',
    'byu': 'びゅ',
    'bye': 'びぇ',
    'byo': 'びょ',

    // P-row
    'pa': 'ぱ',
    'pi': 'ぴ',
    'pu': 'ぷ',
    'pe': 'ぺ',
    'po': 'ぽ',
    'pya': 'ぴゃ',
    'pyi': 'ぴぃ',
    'pyu': 'ぴゅ',
    'pye': 'ぴぇ',
    'pyo': 'ぴょ',

    // V-row
    'va': 'ヴぁ',
    'vi': 'ヴぃ',
    'vu': 'ヴ',
    've': 'ヴぇ',
    'vo': 'ヴぉ',

    // Small kana (x / l)
    'xa': 'ぁ',
    'xi': 'ぃ',
    'xu': 'ぅ',
    'xe': 'ぇ',
    'xo': 'ぉ',
    'la': 'ぁ',
    'li': 'ぃ',
    'lu': 'ぅ',
    'le': 'ぇ',
    'lo': 'ぉ',
    'xya': 'ゃ',
    'xyu': 'ゅ',
    'xyo': 'ょ',
    'lya': 'ゃ',
    'lyu': 'ゅ',
    'lyo': 'ょ',
    'xtsu': 'っ',
    'xtu': 'っ',
    'ltsu': 'っ',
    'ltu': 'っ',
    'xwa': 'ゎ',
    'lwa': 'ゎ',
    'xka': 'ヵ',
    'xke': 'ヶ',
    'lka': 'ヵ',
    'lke': 'ヶ',

    // Long vowel & punctuation
    '-': 'ー',
    ',': '、',
    '.': '。',
    '[': '「',
    ']': '」',
    '/': '・',
  };

  static final Set<String> _prefixes = _buildPrefixes();

  static Set<String> _buildPrefixes() {
    final prefixes = <String>{};
    for (final key in _table.keys) {
      for (var i = 1; i < key.length; i++) {
        prefixes.add(key.substring(0, i));
      }
    }
    return prefixes;
  }

  static bool _isAsciiLetter(String ch) {
    if (ch.length != 1) return false;
    final code = ch.codeUnitAt(0);
    return code >= 97 && code <= 122;
  }

  static bool _isVowel(String ch) =>
      ch == 'a' || ch == 'i' || ch == 'u' || ch == 'e' || ch == 'o';

  /// Processes a single [inputChar] appended to [romajiBuffer].
  static RomajiResult process(String romajiBuffer, String inputChar) {
    final lower = inputChar.toLowerCase();
    final combined = '$romajiBuffer$lower';

    // Exact match in table (e.g., "ka" -> "か", "nn" -> "ん", "-" -> "ー").
    final exact = _table[combined];
    if (exact != null) {
      return RomajiResult(hiragana: exact, remainingRomaji: '');
    }

    // Sokuon (double consonant, excluding 'n' which is handled by 'nn' -> 'ん').
    if (romajiBuffer.length == 1 &&
        romajiBuffer == lower &&
        _isAsciiLetter(lower) &&
        !_isVowel(lower) &&
        lower != 'n') {
      return RomajiResult(hiragana: 'っ', remainingRomaji: lower);
    }

    // Pending 'n' followed by a non-vowel/non-'y' character -> flush 'ん' and re-process.
    if (romajiBuffer == 'n' && lower != 'n' && lower != 'y' && lower != "'") {
      final next = process('', lower);
      return RomajiResult(
        hiragana: 'ん${next.hiragana}',
        remainingRomaji: next.remainingRomaji,
      );
    }

    // Valid prefix of a longer romaji sequence (e.g., "k", "ky", "sh", "ts").
    if (_prefixes.contains(combined)) {
      return RomajiResult(hiragana: '', remainingRomaji: combined);
    }

    // If combined is invalid but we had a buffered prefix, retry with empty buffer.
    if (romajiBuffer.isNotEmpty) {
      final retry = process('', lower);
      return retry;
    }

    // Direct passthrough for digits or unmapped symbols.
    return RomajiResult(hiragana: inputChar, remainingRomaji: '');
  }

  /// Flushes a trailing `'n'` to `'ん'` if present when committing.
  static RomajiResult flush(String romajiBuffer) {
    if (romajiBuffer == 'n') {
      return const RomajiResult(hiragana: 'ん', remainingRomaji: '');
    }
    return RomajiResult(hiragana: '', remainingRomaji: romajiBuffer);
  }
}

/// 12-Key Tenkey character cycling and dakuten/handakuten/small-kana helper.
class TenkeyConverter {
  TenkeyConverter._();

  static const Map<String, List<String>> kanaGroups = {
    'あ': ['あ', 'い', 'う', 'え', 'お'],
    'か': ['か', 'き', 'く', 'け', 'こ'],
    'さ': ['さ', 'し', 'す', 'せ', 'そ'],
    'た': ['た', 'ち', 'つ', 'て', 'と'],
    'な': ['な', 'に', 'ぬ', 'ね', 'の'],
    'は': ['は', 'ひ', 'ふ', 'へ', 'ほ'],
    'ま': ['ま', 'み', 'む', 'め', 'も'],
    'や': ['や', 'ゆ', 'よ'],
    'ら': ['ら', 'り', 'る', 'れ', 'ろ'],
    'わ': ['わ', 'を', 'ん', 'ー'],
    '、': ['、', '。', '！', '？'],
  };

  static const Map<String, List<String>> alphaGroups = {
    'あ': ['@', '.', '/', '-', '_'],
    'か': ['a', 'b', 'c', 'A', 'B', 'C'],
    'さ': ['d', 'e', 'f', 'D', 'E', 'F'],
    'た': ['g', 'h', 'i', 'G', 'H', 'I'],
    'な': ['j', 'k', 'l', 'J', 'K', 'L'],
    'は': ['m', 'n', 'o', 'M', 'N', 'O'],
    'ま': ['p', 'q', 'r', 's', 'P', 'Q', 'R', 'S'],
    'や': ['t', 'u', 'v', 'T', 'U', 'V'],
    'ら': ['w', 'x', 'y', 'z', 'W', 'X', 'Y', 'Z'],
    'わ': ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'],
    '、': [',', '.', '!', '?'],
  };

  static const Map<String, String> _modifierCycle = {
    // Vowels <-> small vowels
    'あ': 'ぁ', 'ぁ': 'あ',
    'い': 'ぃ', 'ぃ': 'い',
    'う': 'ぅ', 'ぅ': 'ヴ', 'ヴ': 'う',
    'え': 'ぇ', 'ぇ': 'え',
    'お': 'ぉ', 'ぉ': 'お',

    // K-row <-> dakuten
    'か': 'が', 'が': 'か',
    'き': 'ぎ', 'ぎ': 'き',
    'く': 'ぐ', 'ぐ': 'く',
    'け': 'げ', 'げ': 'け',
    'こ': 'ご', 'ご': 'こ',

    // S-row <-> dakuten
    'さ': 'ざ', 'ざ': 'さ',
    'し': 'じ', 'じ': 'し',
    'す': 'ず', 'ず': 'す',
    'せ': 'ぜ', 'ぜ': 'せ',
    'そ': 'ぞ', 'ぞ': 'そ',

    // T-row <-> dakuten / small tsu
    'た': 'だ', 'だ': 'た',
    'ち': 'ぢ', 'ぢ': 'ち',
    'つ': 'づ', 'づ': 'っ', 'っ': 'つ',
    'て': 'で', 'で': 'て',
    'と': 'ど', 'ど': 'と',

    // H-row <-> dakuten <-> handakuten
    'は': 'ば', 'ば': 'ぱ', 'ぱ': 'は',
    'ひ': 'び', 'び': 'ぴ', 'ぴ': 'ひ',
    'ふ': 'ぶ', 'ぶ': 'ぷ', 'ぷ': 'ふ',
    'へ': 'べ', 'べ': 'ぺ', 'ぺ': 'へ',
    'ほ': 'ぼ', 'ぼ': 'ぽ', 'ぽ': 'ほ',

    // Y-row <-> small y
    'や': 'ゃ', 'ゃ': 'や',
    'ゆ': 'ゅ', 'ゅ': 'ゆ',
    'よ': 'ょ', 'ょ': 'よ',

    // Wa <-> small wa
    'わ': 'ゎ', 'ゎ': 'わ',
  };

  /// Returns the next character in the dakuten/handakuten/small-kana cycle,
  /// or `null` if [ch] has no modifier variant.
  static String? cycleModifier(String ch) => _modifierCycle[ch];
}
