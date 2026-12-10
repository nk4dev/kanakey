import 'package:flutter/material.dart';

import 'ui/kanakey_panel.dart';
import 'ui/theme.dart';

void main() {
  runApp(const KanaKeyApp());
}

class KanaKeyApp extends StatelessWidget {
  const KanaKeyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KanaKey',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: KanaKeyColors.outerBackdrop,
        colorScheme: const ColorScheme.dark(
          primary: KanaKeyColors.skyBlue,
          surface: KanaKeyColors.panelBackground,
        ),
      ),
      home: const KanaKeyPanel(),
    );
  }
}
