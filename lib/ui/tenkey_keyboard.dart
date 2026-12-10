import 'package:flutter/material.dart';

import 'theme.dart';

/// 12-Key Tenkey (5 Columns x 4 Rows) virtual keyboard for Quest 3S hand tracking.
class TenkeyKeyboard extends StatelessWidget {
  const TenkeyKeyboard({
    super.key,
    required this.isAlphaMode,
    required this.onCharacterGroupTap,
    required this.onModifierTap,
    required this.onMuhenkan,
    required this.onToggleAlphaMode,
    required this.onPrevCandidate,
    required this.onNextCandidate,
    required this.onBackspace,
    required this.onSpace,
    required this.onEnter,
  });

  final bool isAlphaMode;
  final ValueChanged<String> onCharacterGroupTap;
  final VoidCallback onModifierTap;
  final VoidCallback onMuhenkan;
  final VoidCallback onToggleAlphaMode;
  final VoidCallback onPrevCandidate;
  final VoidCallback onNextCandidate;
  final VoidCallback onBackspace;
  final VoidCallback onSpace;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    const gap = KanaKeyMetrics.keyGap;
    const keyH = KanaKeyMetrics.keyHeight;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Columns 1..4 (4 rows)
            Expanded(
              flex: 4,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildFourColRow([
                    _funcButton(label: '←', onPressed: onPrevCandidate),
                    _charGroupButton('あ', isAlphaMode ? '@./' : 'い う え お'),
                    _charGroupButton('か', 'ABC'),
                    _charGroupButton('さ', 'DEF'),
                  ]),
                  const SizedBox(height: gap),
                  _buildFourColRow([
                    _funcButton(label: '→', onPressed: onNextCandidate),
                    _charGroupButton('た', 'GHI'),
                    _charGroupButton('な', 'JKL'),
                    _charGroupButton('は', 'MNO'),
                  ]),
                  const SizedBox(height: gap),
                  _buildFourColRow([
                    _funcButton(
                      label: 'あ/A',
                      isActive: isAlphaMode,
                      onPressed: onToggleAlphaMode,
                    ),
                    _charGroupButton('ま', 'PQRS'),
                    _charGroupButton('や', 'TUV'),
                    _charGroupButton('ら', 'WXYZ'),
                  ]),
                  const SizedBox(height: gap),
                  _buildFourColRow([
                    _funcButton(
                      label: '無変換',
                      fontSize: 13,
                      onPressed: onMuhenkan,
                    ),
                    _funcButton(
                      label: '゛゜小',
                      fontSize: 15,
                      onPressed: onModifierTap,
                    ),
                    _charGroupButton('わ', isAlphaMode ? '0-9' : 'を ん ー'),
                    _charGroupButton('、', isAlphaMode ? ',.!?' : '。 ！ ？'),
                  ]),
                ],
              ),
            ),
            const SizedBox(width: gap),
            // Column 5 (Backspace, Space, and 2-row-tall Enter)
            Expanded(
              flex: 1,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _TenkeyCap(
                    height: keyH,
                    isFunction: true,
                    tooltip: 'Backspace',
                    onPressed: onBackspace,
                    child: const Icon(
                      Icons.backspace_outlined,
                      size: 22,
                      color: KanaKeyColors.committedText,
                    ),
                  ),
                  const SizedBox(height: gap),
                  _TenkeyCap(
                    height: keyH,
                    isFunction: true,
                    tooltip: 'Space',
                    onPressed: onSpace,
                    child: const Icon(
                      Icons.space_bar,
                      size: 22,
                      color: KanaKeyColors.committedText,
                    ),
                  ),
                  const SizedBox(height: gap),
                  _TenkeyCap(
                    height: keyH * 2 + gap,
                    isAccent: true,
                    tooltip: 'Enter',
                    onPressed: onEnter,
                    child: const Icon(
                      Icons.keyboard_return,
                      size: 24,
                      color: KanaKeyColors.committedText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFourColRow(List<Widget> keys) {
    final children = <Widget>[];
    for (var i = 0; i < keys.length; i++) {
      if (i > 0) children.add(const SizedBox(width: KanaKeyMetrics.keyGap));
      children.add(Expanded(child: keys[i]));
    }
    return Row(children: children);
  }

  Widget _charGroupButton(String keyId, String subLabel) {
    final mainLabel = isAlphaMode && keyId == 'あ'
        ? '1@'
        : (isAlphaMode && keyId == 'わ'
            ? '0-9'
            : (isAlphaMode && keyId == '、' ? ',.' : keyId));
    return _TenkeyCap(
      height: KanaKeyMetrics.keyHeight,
      onPressed: () => onCharacterGroupTap(keyId),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            mainLabel,
            style: const TextStyle(
              color: KanaKeyColors.committedText,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subLabel,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: const TextStyle(
              color: KanaKeyColors.mutedText,
              fontSize: 10,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _funcButton({
    required String label,
    required VoidCallback onPressed,
    bool isActive = false,
    double fontSize = 16,
  }) {
    return _TenkeyCap(
      height: KanaKeyMetrics.keyHeight,
      isFunction: true,
      isActive: isActive,
      onPressed: onPressed,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.clip,
        style: TextStyle(
          color: isActive
              ? KanaKeyColors.skyBlue
              : KanaKeyColors.committedText,
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _TenkeyCap extends StatelessWidget {
  const _TenkeyCap({
    required this.height,
    required this.onPressed,
    required this.child,
    this.isFunction = false,
    this.isActive = false,
    this.isAccent = false,
    this.tooltip,
  });

  final double height;
  final VoidCallback onPressed;
  final Widget child;
  final bool isFunction;
  final bool isActive;
  final bool isAccent;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final bgColor = isAccent
        ? KanaKeyColors.skyBlue
        : isActive
            ? KanaKeyColors.skyBlueSurface
            : (isFunction
                ? KanaKeyColors.functionKeyCap
                : KanaKeyColors.standardKeyCap);
    final borderColor = isAccent || isActive
        ? KanaKeyColors.skyBlue
        : KanaKeyColors.keyBorder;

    Widget button = SizedBox(
      height: height,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: borderColor, width: 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onPressed,
          child: Center(child: child),
        ),
      ),
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }

    return button;
  }
}
