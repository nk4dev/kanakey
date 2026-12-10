import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../osc_sender.dart';
import '../remote_input_server.dart';
import '../romaji_converter.dart';
import '../services/kanji_converter.dart';
import 'qwerty_keyboard.dart';
import 'tenkey_keyboard.dart';
import 'theme.dart';

enum KeyboardLayoutType { qwerty, tenkey }

typedef CandidateFetcher = Future<List<String>> Function(String query);
typedef OscInputCallback = Future<void> Function(String text);
typedef OscTypingCallback = Future<void> Function(bool isTyping);
typedef ClipboardWriter = Future<void> Function(String text);

/// Main KanaKey spatial 2D panel widget for Meta Quest 3S.
class KanaKeyPanel extends StatefulWidget {
  const KanaKeyPanel({
    super.key,
    this.candidateFetcher,
    this.oscSender,
    this.typingSender,
    this.clipboardWriter,
    this.enableRemoteServer = true,
  });

  final CandidateFetcher? candidateFetcher;
  final OscInputCallback? oscSender;
  final OscTypingCallback? typingSender;
  final ClipboardWriter? clipboardWriter;
  final bool enableRemoteServer;

  @override
  State<KanaKeyPanel> createState() => _KanaKeyPanelState();
}

class _KanaKeyPanelState extends State<KanaKeyPanel> {
  final FocusNode _focusNode = FocusNode();
  final KanjiConverter _defaultKanjiConverter = KanjiConverter();

  String _committedText = '';
  String _hiraganaBuffer = '';
  String _romajiBuffer = '';
  List<String> _candidates = const [];
  int _selectedCandidateIndex = 0;

  KeyboardLayoutType _layoutType = KeyboardLayoutType.qwerty;
  bool _isAlphaMode = false;
  bool _isShiftActive = false;
  bool _isCapsActive = false;
  bool _isCompactMode = false;
  bool _autoCompactOnPhysical = true;
  bool _manualOverride = false;

  String? _lastTenkeyGroup;
  int _lastTenkeyIndex = 0;
  DateTime? _lastTenkeyTapTime;

  bool _showCursor = true;
  Timer? _cursorTimer;

  bool _isTypingSent = false;
  Timer? _typingIdleTimer;
  String _statusMessage = 'Space: 変換  Enter: 確定/送信  Esc: 短冊';

  RemoteInputServer? _remoteServer;
  String? _remoteUrl;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_handleHardwareKey);
    _cursorTimer = Timer.periodic(const Duration(milliseconds: 530), (_) {
      if (!mounted) return;
      setState(() => _showCursor = !_showCursor);
    });
    if (widget.enableRemoteServer) {
      unawaited(_startRemoteServer());
    }
  }

  Future<void> _startRemoteServer() async {
    final writeClipboard = widget.clipboardWriter ??
        (value) => Clipboard.setData(ClipboardData(text: value));
    final sendOsc = widget.oscSender ?? OscSender.sendChatboxInput;
    final sendTyping = widget.typingSender ?? OscSender.sendChatboxTyping;

    final server = RemoteInputServer(
      onTyping: sendTyping,
      onSubmit: (text) async {
        await Future.wait([
          writeClipboard(text),
          sendOsc(text),
        ]);
        if (!mounted) return;
        setState(() {
          _statusMessage = 'スマホから送信: $text';
        });
      },
    );
    _remoteServer = server;
    try {
      final url = await server.start();
      if (!mounted) return;
      setState(() {
        _remoteUrl = url ?? 'http://127.0.0.1:${server.boundPort}';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _remoteUrl = null;
      });
    }
  }

  @override
  void dispose() {
    unawaited(_remoteServer?.stop());
    _typingIdleTimer?.cancel();
    _cursorTimer?.cancel();
    HardwareKeyboard.instance.removeHandler(_handleHardwareKey);
    _focusNode.dispose();
    super.dispose();
  }

  String get _modeBadgeText {
    if (_isAlphaMode) return '半角英数';
    return _layoutType == KeyboardLayoutType.qwerty
        ? 'かな入力 (ローマ字)'
        : 'かな入力 (テンキー)';
  }

  bool _handleHardwareKey(KeyEvent event) {
    if (event is KeyDownEvent &&
        _autoCompactOnPhysical &&
        !_manualOverride &&
        !_isCompactMode &&
        mounted) {
      setState(() {
        _isCompactMode = true;
        _statusMessage = '物理キーボード検知: 短冊モード';
      });
    }
    return false;
  }

  KeyEventResult _handleFocusKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.escape) {
      setState(() {
        _manualOverride = false;
        _isCompactMode = true;
        _statusMessage = '短冊モードへ戻しました';
      });
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.backspace) {
      _handleBackspace();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.space) {
      _handleSpace();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      _handleEnter();
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowLeft) {
      _moveCandidate(-1);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowRight) {
      _moveCandidate(1);
      return KeyEventResult.handled;
    }

    final char = event.character;
    if (char != null && char.length == 1) {
      final code = char.codeUnitAt(0);
      if (code >= 0x20 && code <= 0x7E) {
        _handleCharacterInput(char);
        return KeyEventResult.handled;
      }
    }

    return KeyEventResult.ignored;
  }

  void _withFocus(VoidCallback action) {
    action();
    _focusNode.requestFocus();
  }

  void _syncTypingIndicator() {
    final sendTyping = widget.typingSender ?? OscSender.sendChatboxTyping;
    final hasActiveBuffer =
        _hiraganaBuffer.isNotEmpty || _romajiBuffer.isNotEmpty;

    if (hasActiveBuffer) {
      _typingIdleTimer?.cancel();
      _typingIdleTimer = Timer(const Duration(seconds: 3), () {
        if (!mounted) return;
        if (_isTypingSent) {
          _isTypingSent = false;
          unawaited(sendTyping(false));
        }
      });
      if (!_isTypingSent) {
        _isTypingSent = true;
        unawaited(sendTyping(true));
      }
    } else {
      _typingIdleTimer?.cancel();
      if (_isTypingSent) {
        _isTypingSent = false;
        unawaited(sendTyping(false));
      }
    }
  }

  void _resetTenkeyCycle() {
    _lastTenkeyGroup = null;
    _lastTenkeyIndex = 0;
    _lastTenkeyTapTime = null;
  }

  void _handleCharacterInput(String char) {
    _resetTenkeyCycle();

    if (_isAlphaMode) {
      setState(() {
        _committedText += char;
        _isShiftActive = false;
      });
      return;
    }

    final result = RomajiConverter.process(_romajiBuffer, char);
    setState(() {
      _hiraganaBuffer += result.hiragana;
      _romajiBuffer = result.remainingRomaji;
      _isShiftActive = false;
    });
    _syncTypingIndicator();

    if (result.hiragana.isNotEmpty) {
      _refreshCandidates();
    }
  }

  void _handleTenkeyGroupTap(String groupKey) {
    if (_isAlphaMode) {
      final group = TenkeyConverter.alphaGroups[groupKey];
      if (group == null || group.isEmpty) return;
      final now = DateTime.now();
      final isCycling = _lastTenkeyGroup == groupKey &&
          _lastTenkeyTapTime != null &&
          now.difference(_lastTenkeyTapTime!) < const Duration(seconds: 2) &&
          _committedText.isNotEmpty;

      setState(() {
        if (isCycling) {
          _lastTenkeyIndex = (_lastTenkeyIndex + 1) % group.length;
          _committedText =
              _committedText.substring(0, _committedText.length - 1) +
                  group[_lastTenkeyIndex];
        } else {
          _lastTenkeyGroup = groupKey;
          _lastTenkeyIndex = 0;
          _committedText += group.first;
        }
        _lastTenkeyTapTime = now;
      });
      return;
    }

    final group = TenkeyConverter.kanaGroups[groupKey];
    if (group == null || group.isEmpty) return;

    final now = DateTime.now();
    final isCycling = _lastTenkeyGroup == groupKey &&
        _lastTenkeyTapTime != null &&
        now.difference(_lastTenkeyTapTime!) < const Duration(seconds: 2) &&
        _hiraganaBuffer.isNotEmpty;

    setState(() {
      if (isCycling) {
        _lastTenkeyIndex = (_lastTenkeyIndex + 1) % group.length;
        _hiraganaBuffer =
            _hiraganaBuffer.substring(0, _hiraganaBuffer.length - 1) +
                group[_lastTenkeyIndex];
      } else {
        _lastTenkeyGroup = groupKey;
        _lastTenkeyIndex = 0;
        _hiraganaBuffer += group.first;
      }
      _lastTenkeyTapTime = now;
    });
    _syncTypingIndicator();

    _refreshCandidates();
  }

  void _handleTenkeyModifier() {
    _resetTenkeyCycle();
    if (_isAlphaMode || _hiraganaBuffer.isEmpty) return;

    final lastChar = _hiraganaBuffer.substring(_hiraganaBuffer.length - 1);
    final nextChar = TenkeyConverter.cycleModifier(lastChar);
    if (nextChar == null) return;

    setState(() {
      _hiraganaBuffer =
          _hiraganaBuffer.substring(0, _hiraganaBuffer.length - 1) + nextChar;
    });
    _syncTypingIndicator();
    _refreshCandidates();
  }

  void _handleBackspace() {
    _resetTenkeyCycle();
    if (_romajiBuffer.isNotEmpty) {
      setState(() {
        _romajiBuffer = _romajiBuffer.substring(0, _romajiBuffer.length - 1);
      });
      _syncTypingIndicator();
      return;
    }

    if (_hiraganaBuffer.isNotEmpty) {
      setState(() {
        _hiraganaBuffer =
            _hiraganaBuffer.substring(0, _hiraganaBuffer.length - 1);
      });
      _syncTypingIndicator();
      if (_hiraganaBuffer.isEmpty) {
        setState(() {
          _candidates = const [];
          _selectedCandidateIndex = 0;
        });
      } else {
        _refreshCandidates();
      }
      return;
    }

    if (_committedText.isNotEmpty) {
      setState(() {
        _committedText =
            _committedText.substring(0, _committedText.length - 1);
      });
    }
  }

  void _handleSpace() {
    _resetTenkeyCycle();
    if (_candidates.isNotEmpty) {
      _commitCandidate(_selectedCandidateIndex);
    } else if (_hiraganaBuffer.isNotEmpty) {
      _commitRawHiragana();
    } else {
      setState(() {
        _committedText += _isAlphaMode ? ' ' : '　';
      });
    }
  }

  void _handleEnter() {
    _resetTenkeyCycle();
    if (_hiraganaBuffer.isNotEmpty || _romajiBuffer.isNotEmpty) {
      _commitRawHiragana();
    } else if (_committedText.isNotEmpty) {
      unawaited(_sendAndCopy());
    }
  }

  void _handleMuhenkan() {
    _resetTenkeyCycle();
    if (_hiraganaBuffer.isNotEmpty || _romajiBuffer.isNotEmpty) {
      _commitRawHiragana();
    }
  }

  void _handleHenkan() {
    _resetTenkeyCycle();
    if (_candidates.isNotEmpty) {
      _moveCandidate(1);
    } else if (_hiraganaBuffer.isNotEmpty) {
      _refreshCandidates();
    }
  }

  void _moveCandidate(int delta) {
    if (_candidates.isEmpty) return;
    setState(() {
      _selectedCandidateIndex =
          (_selectedCandidateIndex + delta) % _candidates.length;
      if (_selectedCandidateIndex < 0) {
        _selectedCandidateIndex += _candidates.length;
      }
    });
  }

  void _commitCandidate(int index) {
    if (index < 0 || index >= _candidates.length) return;
    setState(() {
      _committedText += _candidates[index];
      _hiraganaBuffer = '';
      _romajiBuffer = '';
      _candidates = const [];
      _selectedCandidateIndex = 0;
    });
    _syncTypingIndicator();
  }

  void _commitRawHiragana() {
    final flushed = RomajiConverter.flush(_romajiBuffer);
    final raw = '$_hiraganaBuffer${flushed.hiragana}';
    if (raw.isEmpty) return;
    setState(() {
      _committedText += raw;
      _hiraganaBuffer = '';
      _romajiBuffer = '';
      _candidates = const [];
      _selectedCandidateIndex = 0;
    });
    _syncTypingIndicator();
  }

  void _handleCommitButton() {
    _resetTenkeyCycle();
    if (_candidates.isNotEmpty) {
      _commitCandidate(_selectedCandidateIndex);
    } else {
      _commitRawHiragana();
    }
  }

  void _clearAll() {
    _resetTenkeyCycle();
    setState(() {
      _committedText = '';
      _hiraganaBuffer = '';
      _romajiBuffer = '';
      _candidates = const [];
      _selectedCandidateIndex = 0;
      _statusMessage = '入力をクリアしました';
    });
    _syncTypingIndicator();
  }

  Future<void> _refreshCandidates() async {
    final query = _hiraganaBuffer;
    if (query.isEmpty) {
      setState(() {
        _candidates = const [];
        _selectedCandidateIndex = 0;
      });
      return;
    }

    final fetcher =
        widget.candidateFetcher ?? _defaultKanjiConverter.fetchCandidates;
    final fetched = await fetcher(query);
    if (!mounted || _hiraganaBuffer != query) return;

    setState(() {
      _candidates = fetched.isEmpty ? [query] : fetched;
      _selectedCandidateIndex = 0;
    });
  }

  Future<void> _sendAndCopy() async {
    if (_candidates.isNotEmpty) {
      _commitCandidate(_selectedCandidateIndex);
    } else if (_hiraganaBuffer.isNotEmpty || _romajiBuffer.isNotEmpty) {
      _commitRawHiragana();
    }

    final text = _committedText.trim();
    if (text.isEmpty) return;

    final writeClipboard = widget.clipboardWriter ??
        (value) => Clipboard.setData(ClipboardData(text: value));
    final sendOsc = widget.oscSender ?? OscSender.sendChatboxInput;

    await Future.wait([
      writeClipboard(text),
      sendOsc(text),
    ]);
    if (!mounted) return;
    setState(() {
      _statusMessage = 'OSC & クリップボードに送信しました';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: KanaKeyColors.outerBackdrop,
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleFocusKeyEvent,
        child: Container(
          color: KanaKeyColors.panelBackground,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildInputPreviewBox()),
              const SizedBox(height: 10),
              _buildCandidateBar(),
              const SizedBox(height: 10),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _isCompactMode
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _buildKeyboardDrawer(),
                      ),
              ),
              _buildBottomActionBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputPreviewBox() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: KanaKeyColors.inputCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: KanaKeyColors.inputBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Text.rich(
                      TextSpan(
                        style: const TextStyle(fontSize: 22, height: 1.3),
                        children: [
                          TextSpan(
                            text: _committedText,
                            style: const TextStyle(
                              color: KanaKeyColors.committedText,
                            ),
                          ),
                          TextSpan(
                            text: _hiraganaBuffer,
                            style: const TextStyle(
                              color: KanaKeyColors.hiraganaText,
                              decoration: TextDecoration.underline,
                              decorationColor: KanaKeyColors.skyBlue,
                              decorationThickness: 2,
                            ),
                          ),
                          TextSpan(
                            text: _romajiBuffer,
                            style: const TextStyle(
                              color: KanaKeyColors.romajiText,
                            ),
                          ),
                          TextSpan(
                            text: '▌',
                            style: TextStyle(
                              color: _showCursor
                                  ? KanaKeyColors.skyBlue
                                  : Colors.transparent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: KanaKeyColors.skyBlueSurface,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: KanaKeyColors.skyBlue.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        _modeBadgeText,
                        style: const TextStyle(
                          color: KanaKeyColors.skyBlue,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _statusMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: KanaKeyColors.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    if (_remoteUrl != null) ...[
                      const SizedBox(width: 8),
                      Material(
                        color: KanaKeyColors.functionKeyCap,
                        borderRadius: BorderRadius.circular(6),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () => _withFocus(() {
                            final url = _remoteUrl!;
                            final writeClipboard = widget.clipboardWriter ??
                                (value) => Clipboard.setData(
                                      ClipboardData(text: value),
                                    );
                            unawaited(writeClipboard(url));
                            setState(() {
                              _statusMessage = '遠隔入力URLをコピーしました';
                            });
                          }),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.phonelink,
                                  size: 13,
                                  color: KanaKeyColors.skyBlue,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _remoteUrl!,
                                  style: const TextStyle(
                                    color: KanaKeyColors.hiraganaText,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 48,
              height: 48,
              child: Material(
                color: KanaKeyColors.functionKeyCap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(color: KanaKeyColors.keyBorder),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => _withFocus(_clearAll),
                  child: const Icon(
                    Icons.close,
                    color: KanaKeyColors.committedText,
                    size: 22,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCandidateBar() {
    return SizedBox(
      height: KanaKeyMetrics.candidateBarHeight,
      child: _candidates.isEmpty
          ? Container(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: KanaKeyColors.inputCard.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: KanaKeyColors.inputBorder),
              ),
              child: const Text(
                '変換候補',
                style: TextStyle(
                  color: KanaKeyColors.mutedText,
                  fontSize: 14,
                ),
              ),
            )
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _candidates.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final isSelected = index == _selectedCandidateIndex;
                final isRawHiragana =
                    index == 0 && _candidates[index] == _hiraganaBuffer;
                final style = ButtonStyle(
                  minimumSize: const WidgetStatePropertyAll(
                    Size(0, KanaKeyMetrics.candidateChipHeight),
                  ),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 20),
                  ),
                  backgroundColor: WidgetStatePropertyAll(
                    isSelected
                        ? KanaKeyColors.skyBlueSurface
                        : (isRawHiragana
                            ? KanaKeyColors.functionKeyCap
                            : KanaKeyColors.standardKeyCap),
                  ),
                  foregroundColor: WidgetStatePropertyAll(
                    isSelected
                        ? KanaKeyColors.committedText
                        : KanaKeyColors.committedText,
                  ),
                  side: WidgetStatePropertyAll(
                    BorderSide(
                      color: isSelected
                          ? KanaKeyColors.skyBlue
                          : KanaKeyColors.keyBorder,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                );
                final label = Text(
                  _candidates[index],
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight:
                        isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                );

                return isRawHiragana
                    ? FilledButton.tonal(
                        style: style,
                        onPressed: () =>
                            _withFocus(() => _commitCandidate(index)),
                        child: label,
                      )
                    : FilledButton(
                        style: style,
                        onPressed: () =>
                            _withFocus(() => _commitCandidate(index)),
                        child: label,
                      );
              },
            ),
    );
  }

  Widget _buildKeyboardDrawer() {
    if (_layoutType == KeyboardLayoutType.qwerty) {
      return QwertyKeyboard(
        isAlphaMode: _isAlphaMode,
        isShiftActive: _isShiftActive,
        isCapsActive: _isCapsActive,
        onCharacterTap: (ch) => _withFocus(() => _handleCharacterInput(ch)),
        onBackspace: () => _withFocus(_handleBackspace),
        onSpace: () => _withFocus(_handleSpace),
        onEnter: () => _withFocus(_handleEnter),
        onTab: () => _withFocus(() => _handleCharacterInput('\t')),
        onShiftTap: () => _withFocus(() {
          setState(() => _isShiftActive = !_isShiftActive);
        }),
        onCapsAlphaTap: () => _withFocus(() {
          setState(() {
            if (_isAlphaMode) {
              _isCapsActive = !_isCapsActive;
            } else {
              _isAlphaMode = true;
            }
          });
        }),
        onMuhenkan: () => _withFocus(_handleMuhenkan),
        onHenkan: () => _withFocus(_handleHenkan),
        onKanaTap: () => _withFocus(() {
          setState(() {
            _isAlphaMode = false;
            _isCapsActive = false;
          });
        }),
        onArrowLeft: () => _withFocus(() => _moveCandidate(-1)),
        onArrowDown: () => _withFocus(() => _moveCandidate(1)),
        onArrowUp: () => _withFocus(() => _moveCandidate(-1)),
        onArrowRight: () => _withFocus(() => _moveCandidate(1)),
        onModifierNoop: () => _withFocus(() {}),
      );
    }

    return TenkeyKeyboard(
      isAlphaMode: _isAlphaMode,
      onCharacterGroupTap: (keyId) =>
          _withFocus(() => _handleTenkeyGroupTap(keyId)),
      onModifierTap: () => _withFocus(_handleTenkeyModifier),
      onMuhenkan: () => _withFocus(_handleMuhenkan),
      onToggleAlphaMode: () => _withFocus(() {
        _resetTenkeyCycle();
        setState(() => _isAlphaMode = !_isAlphaMode);
      }),
      onPrevCandidate: () => _withFocus(() => _moveCandidate(-1)),
      onNextCandidate: () => _withFocus(() => _moveCandidate(1)),
      onBackspace: () => _withFocus(_handleBackspace),
      onSpace: () => _withFocus(_handleSpace),
      onEnter: () => _withFocus(_handleEnter),
    );
  }

  Widget _buildBottomActionBar() {
    const h = KanaKeyMetrics.actionButtonHeight;

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _actionPill(
                  height: h,
                  label: _isAlphaMode ? 'A' : 'あ',
                  isActive: _isAlphaMode,
                  onTap: () => _withFocus(() {
                    _resetTenkeyCycle();
                    setState(() => _isAlphaMode = !_isAlphaMode);
                  }),
                ),
                const SizedBox(width: 8),
                _segmentedControl(
                  height: h,
                  leftLabel: 'QWERTY',
                  rightLabel: 'テンキー',
                  isLeftSelected: _layoutType == KeyboardLayoutType.qwerty,
                  onSelectLeft: () => _withFocus(() {
                    _resetTenkeyCycle();
                    setState(() {
                      _layoutType = KeyboardLayoutType.qwerty;
                      _statusMessage = 'QWERTY配列に切り替えました';
                    });
                  }),
                  onSelectRight: () => _withFocus(() {
                    _resetTenkeyCycle();
                    setState(() {
                      _layoutType = KeyboardLayoutType.tenkey;
                      _statusMessage = 'テンキー配列に切り替えました';
                    });
                  }),
                ),
                const SizedBox(width: 8),
                _actionPill(
                  height: h,
                  label: _autoCompactOnPhysical
                      ? '自動切替: ON'
                      : '自動切替: OFF',
                  isActive: _autoCompactOnPhysical,
                  onTap: () => _withFocus(() {
                    setState(
                      () => _autoCompactOnPhysical = !_autoCompactOnPhysical,
                    );
                  }),
                ),
                const SizedBox(width: 8),
                _iconSegmentedControl(
                  height: h,
                  leftIcon: Icons.keyboard_alt_outlined,
                  rightIcon: Icons.view_agenda_outlined,
                  isLeftSelected: !_isCompactMode,
                  onSelectLeft: () => _withFocus(() {
                    setState(() {
                      _isCompactMode = false;
                      _manualOverride = true;
                      _statusMessage = 'フル表示に切り替えました';
                    });
                  }),
                  onSelectRight: () => _withFocus(() {
                    setState(() {
                      _isCompactMode = true;
                      _manualOverride = false;
                      _statusMessage = 'コンパクト表示に切り替えました';
                    });
                  }),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _iconActionButton(
          height: h,
          minWidth: 76,
          icon: Icons.check,
          isAccent: false,
          onTap: () => _withFocus(_handleCommitButton),
        ),
        const SizedBox(width: 8),
        _iconActionButton(
          height: h,
          minWidth: 104,
          icon: Icons.send,
          isAccent: true,
          onTap: () => _withFocus(() => unawaited(_sendAndCopy())),
        ),
      ],
    );
  }

  Widget _actionPill({
    required double height,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      height: height,
      child: Material(
        color: isActive
            ? KanaKeyColors.skyBlueSurface
            : KanaKeyColors.functionKeyCap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: isActive ? KanaKeyColors.skyBlue : KanaKeyColors.keyBorder,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: isActive
                      ? KanaKeyColors.skyBlue
                      : KanaKeyColors.committedText,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _segmentedControl({
    required double height,
    required String leftLabel,
    required String rightLabel,
    required bool isLeftSelected,
    required VoidCallback onSelectLeft,
    required VoidCallback onSelectRight,
  }) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: KanaKeyColors.functionKeyCap,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KanaKeyColors.keyBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segmentItem(
            selected: isLeftSelected,
            onTap: onSelectLeft,
            child: Text(
              leftLabel,
              style: TextStyle(
                color: isLeftSelected
                    ? KanaKeyColors.skyBlue
                    : KanaKeyColors.mutedText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(width: 4),
          _segmentItem(
            selected: !isLeftSelected,
            onTap: onSelectRight,
            child: Text(
              rightLabel,
              style: TextStyle(
                color: !isLeftSelected
                    ? KanaKeyColors.skyBlue
                    : KanaKeyColors.mutedText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconSegmentedControl({
    required double height,
    required IconData leftIcon,
    required IconData rightIcon,
    required bool isLeftSelected,
    required VoidCallback onSelectLeft,
    required VoidCallback onSelectRight,
  }) {
    return Container(
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: KanaKeyColors.functionKeyCap,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: KanaKeyColors.keyBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _segmentItem(
            selected: isLeftSelected,
            onTap: onSelectLeft,
            child: Icon(
              leftIcon,
              size: 20,
              color: isLeftSelected
                  ? KanaKeyColors.skyBlue
                  : KanaKeyColors.mutedText,
            ),
          ),
          const SizedBox(width: 4),
          _segmentItem(
            selected: !isLeftSelected,
            onTap: onSelectRight,
            child: Icon(
              rightIcon,
              size: 20,
              color: !isLeftSelected
                  ? KanaKeyColors.skyBlue
                  : KanaKeyColors.mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _segmentItem({
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return Material(
      color: selected ? KanaKeyColors.skyBlueSurface : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Center(child: child),
        ),
      ),
    );
  }

  Widget _iconActionButton({
    required double height,
    required double minWidth,
    required IconData icon,
    required bool isAccent,
    required VoidCallback onTap,
  }) {
    return ConstrainedBox(
      constraints: BoxConstraints(minWidth: minWidth, minHeight: height),
      child: SizedBox(
        height: height,
        child: Material(
          color: isAccent ? KanaKeyColors.skyBlue : KanaKeyColors.standardKeyCap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: isAccent ? KanaKeyColors.skyBlue : KanaKeyColors.keyBorder,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Center(
              child: Icon(
                icon,
                size: 24,
                color: KanaKeyColors.committedText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
