import 'package:flutter/material.dart';

import 'theme.dart';

/// PC JIS 5-Row QWERTY virtual keyboard optimized for Quest 3S hand tracking.
class QwertyKeyboard extends StatelessWidget {
  const QwertyKeyboard({
    super.key,
    required this.isAlphaMode,
    required this.isShiftActive,
    required this.isCapsActive,
    required this.onCharacterTap,
    required this.onBackspace,
    required this.onSpace,
    required this.onEnter,
    required this.onTab,
    required this.onShiftTap,
    required this.onCapsAlphaTap,
    required this.onMuhenkan,
    required this.onHenkan,
    required this.onKanaTap,
    required this.onArrowLeft,
    required this.onArrowDown,
    required this.onArrowUp,
    required this.onArrowRight,
    required this.onModifierNoop,
  });

  final bool isAlphaMode;
  final bool isShiftActive;
  final bool isCapsActive;
  final ValueChanged<String> onCharacterTap;
  final VoidCallback onBackspace;
  final VoidCallback onSpace;
  final VoidCallback onEnter;
  final VoidCallback onTab;
  final VoidCallback onShiftTap;
  final VoidCallback onCapsAlphaTap;
  final VoidCallback onMuhenkan;
  final VoidCallback onHenkan;
  final VoidCallback onKanaTap;
  final VoidCallback onArrowLeft;
  final VoidCallback onArrowDown;
  final VoidCallback onArrowUp;
  final VoidCallback onArrowRight;
  final VoidCallback onModifierNoop;

  @override
  Widget build(BuildContext context) {
    const gap = KanaKeyMetrics.keyGap;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildRow([
          _charKey('1', shift: '!'),
          _charKey('2', shift: '"'),
          _charKey('3', shift: '#'),
          _charKey('4', shift: '\$'),
          _charKey('5', shift: '%'),
          _charKey('6', shift: '&'),
          _charKey('7', shift: "'"),
          _charKey('8', shift: '('),
          _charKey('9', shift: ')'),
          _charKey('0'),
          _charKey('-', shift: '='),
          _charKey('^', shift: '~'),
          _charKey('¥', shift: '|'),
          _iconKey(
            icon: Icons.backspace_outlined,
            flex: 1.75,
            onPressed: onBackspace,
            tooltip: 'Backspace',
          ),
        ]),
        const SizedBox(height: gap),
        _buildRow([
          _iconKey(
            icon: Icons.keyboard_tab,
            flex: 1.35,
            onPressed: onTab,
            tooltip: 'Tab',
          ),
          _letterKey('Q'),
          _letterKey('W'),
          _letterKey('E'),
          _letterKey('R'),
          _letterKey('T'),
          _letterKey('Y'),
          _letterKey('U'),
          _letterKey('I'),
          _letterKey('O'),
          _letterKey('P'),
          _charKey('@', shift: '`'),
          _charKey('[', shift: '{'),
          _iconKey(
            icon: Icons.keyboard_return,
            flex: 1.8,
            onPressed: onEnter,
            isAccent: true,
            tooltip: 'Enter',
          ),
        ]),
        const SizedBox(height: gap),
        _buildRow([
          _labelKey(
            label: 'A/⇪',
            flex: 1.55,
            isFunction: true,
            isActive: isAlphaMode || isCapsActive,
            onPressed: onCapsAlphaTap,
          ),
          _letterKey('A'),
          _letterKey('S'),
          _letterKey('D'),
          _letterKey('F', isHomeKey: true),
          _letterKey('G'),
          _letterKey('H'),
          _letterKey('J', isHomeKey: true),
          _letterKey('K'),
          _letterKey('L'),
          _charKey(';', shift: '+'),
          _charKey(':', shift: '*'),
          _charKey(']', shift: '}', flex: 1.35),
        ]),
        const SizedBox(height: gap),
        _buildRow([
          _iconKey(
            icon: Icons.arrow_upward,
            flex: 1.8,
            isActive: isShiftActive,
            onPressed: onShiftTap,
            tooltip: 'Shift',
          ),
          _letterKey('Z'),
          _letterKey('X'),
          _letterKey('C'),
          _letterKey('V'),
          _letterKey('B'),
          _letterKey('N'),
          _letterKey('M'),
          _charKey(',', shift: '<'),
          _charKey('.', shift: '>'),
          _charKey('/', shift: '?'),
          _charKey('\\', shift: '_', subLabel: 'ろ'),
          _iconKey(
            icon: Icons.arrow_upward,
            flex: 1.7,
            isActive: isShiftActive,
            onPressed: onShiftTap,
            tooltip: 'Shift',
          ),
        ]),
        const SizedBox(height: gap),
        _buildRow([
          _labelKey(
            label: '⌃',
            flex: 1.1,
            isFunction: true,
            onPressed: onModifierNoop,
          ),
          _labelKey(
            label: '⌥',
            flex: 1.1,
            isFunction: true,
            onPressed: onModifierNoop,
          ),
          _labelKey(
            label: '無変換',
            flex: 1.35,
            isFunction: true,
            fontSize: 13,
            onPressed: onMuhenkan,
          ),
          _iconKey(
            icon: Icons.space_bar,
            flex: 3.9,
            isFunction: false,
            onPressed: onSpace,
            tooltip: 'Space',
          ),
          _labelKey(
            label: '変換',
            flex: 1.3,
            isFunction: true,
            fontSize: 13,
            onPressed: onHenkan,
          ),
          _labelKey(
            label: 'かな',
            flex: 1.25,
            isFunction: true,
            isActive: !isAlphaMode,
            fontSize: 13,
            onPressed: onKanaTap,
          ),
          _labelKey(label: '←', flex: 1.0, isFunction: true, onPressed: onArrowLeft),
          _labelKey(label: '↓', flex: 1.0, isFunction: true, onPressed: onArrowDown),
          _labelKey(label: '↑', flex: 1.0, isFunction: true, onPressed: onArrowUp),
          _labelKey(label: '→', flex: 1.0, isFunction: true, onPressed: onArrowRight),
        ]),
      ],
    );
  }

  Widget _buildRow(List<Widget> children) {
    final spaced = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) spaced.add(const SizedBox(width: KanaKeyMetrics.keyGap));
      spaced.add(children[i]);
    }
    return Row(children: spaced);
  }

  Widget _letterKey(String upper, {bool isHomeKey = false}) {
    final useUpper = isAlphaMode && (isShiftActive != isCapsActive);
    final display = useUpper || !isAlphaMode ? upper : upper.toLowerCase();
    final emit = useUpper ? upper : upper.toLowerCase();
    return _KeyCap(
      flex: 1.0,
      onPressed: () => onCharacterTap(emit),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            display,
            style: const TextStyle(
              color: KanaKeyColors.committedText,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isHomeKey)
            Container(
              margin: const EdgeInsets.only(top: 3),
              width: 14,
              height: 2,
              decoration: BoxDecoration(
                color: KanaKeyColors.skyBlue.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
        ],
      ),
    );
  }

  Widget _charKey(
    String primary, {
    String? shift,
    String? subLabel,
    double flex = 1.0,
  }) {
    final emit = (isShiftActive && shift != null) ? shift : primary;
    return _KeyCap(
      flex: flex,
      onPressed: () => onCharacterTap(emit),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (shift != null)
            Text(
              shift,
              style: TextStyle(
                color: isShiftActive
                    ? KanaKeyColors.skyBlue
                    : KanaKeyColors.mutedText,
                fontSize: 10,
                height: 1.0,
              ),
            ),
          Text(
            primary,
            style: const TextStyle(
              color: KanaKeyColors.committedText,
              fontSize: 15,
              fontWeight: FontWeight.w500,
              height: 1.15,
            ),
          ),
          if (subLabel != null)
            Text(
              subLabel,
              style: const TextStyle(
                color: KanaKeyColors.mutedText,
                fontSize: 9,
                height: 1.0,
              ),
            ),
        ],
      ),
    );
  }

  Widget _labelKey({
    required String label,
    required double flex,
    required VoidCallback onPressed,
    bool isFunction = false,
    bool isActive = false,
    double fontSize = 15,
  }) {
    return _KeyCap(
      flex: flex,
      isFunction: isFunction,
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

  Widget _iconKey({
    required IconData icon,
    required double flex,
    required VoidCallback onPressed,
    bool isFunction = true,
    bool isActive = false,
    bool isAccent = false,
    String? tooltip,
  }) {
    return _KeyCap(
      flex: flex,
      isFunction: isFunction,
      isActive: isActive,
      isAccent: isAccent,
      tooltip: tooltip,
      onPressed: onPressed,
      child: Icon(
        icon,
        size: 20,
        color: isAccent
            ? KanaKeyColors.committedText
            : (isActive ? KanaKeyColors.skyBlue : KanaKeyColors.committedText),
      ),
    );
  }
}

class _KeyCap extends StatelessWidget {
  const _KeyCap({
    required this.flex,
    required this.onPressed,
    required this.child,
    this.isFunction = false,
    this.isActive = false,
    this.isAccent = false,
    this.tooltip,
  });

  final double flex;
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
      height: KanaKeyMetrics.keyHeight,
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

    return Expanded(
      flex: (flex * 100).round(),
      child: button,
    );
  }
}
