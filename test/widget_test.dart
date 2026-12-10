import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kanakey/osc_sender.dart';
import 'package:kanakey/romaji_converter.dart';
import 'package:kanakey/services/kanji_converter.dart';
import 'package:kanakey/ui/kanakey_panel.dart';
import 'package:kanakey/ui/tenkey_keyboard.dart';

void main() {
  group('RomajiConverter', () {
    test('converts basic syllables, digraphs, and long vowels', () {
      var romaji = '';
      final out = StringBuffer();
      for (final ch in 'kyou-'.split('')) {
        final res = RomajiConverter.process(romaji, ch);
        out.write(res.hiragana);
        romaji = res.remainingRomaji;
      }
      expect(out.toString(), 'きょうー');
      expect(romaji, '');
    });

    test('handles sokuon double consonants and n before consonants', () {
      var romaji = '';
      final out = StringBuffer();
      for (final ch in 'kitte'.split('')) {
        final res = RomajiConverter.process(romaji, ch);
        out.write(res.hiragana);
        romaji = res.remainingRomaji;
      }
      expect(out.toString(), 'きって');
      expect(romaji, '');

      out.clear();
      for (final ch in 'kanji'.split('')) {
        final res = RomajiConverter.process(romaji, ch);
        out.write(res.hiragana);
        romaji = res.remainingRomaji;
      }
      expect(out.toString(), 'かんじ');
      expect(romaji, '');

      final flushed = RomajiConverter.flush('n');
      expect(flushed.hiragana, 'ん');
      expect(flushed.remainingRomaji, '');
    });

    test('handles nya without premature n flush', () {
      var romaji = '';
      final out = StringBuffer();
      for (final ch in 'nya'.split('')) {
        final res = RomajiConverter.process(romaji, ch);
        out.write(res.hiragana);
        romaji = res.remainingRomaji;
      }
      expect(out.toString(), 'にゃ');
    });
  });

  group('TenkeyConverter', () {
    test('cycles dakuten, handakuten, and small kana', () {
      expect(TenkeyConverter.cycleModifier('は'), 'ば');
      expect(TenkeyConverter.cycleModifier('ば'), 'ぱ');
      expect(TenkeyConverter.cycleModifier('ぱ'), 'は');
      expect(TenkeyConverter.cycleModifier('つ'), 'づ');
      expect(TenkeyConverter.cycleModifier('づ'), 'っ');
      expect(TenkeyConverter.cycleModifier('っ'), 'つ');
    });
  });

  group('OscSender', () {
    test('builds 4-byte padded OSC 1.0 packet for /chatbox/input', () {
      final packet = OscSender.buildChatboxPacket('hello', sendImmediately: true);
      expect(packet.length % 4, 0);
      // /chatbox/input (14) + \0 + \0 = 16
      // ,sT (3) + \0 = 4
      // hello (5) + \0 + \0\0 = 8
      expect(packet.length, 28);
      expect(utf8.decode(packet.sublist(0, 14)), '/chatbox/input');
      expect(packet[14], 0);
      expect(packet[15], 0);
      expect(utf8.decode(packet.sublist(16, 19)), ',sT');
      expect(packet[19], 0);
      expect(utf8.decode(packet.sublist(20, 25)), 'hello');
      expect(packet.sublist(25, 28), [0, 0, 0]);
    });

    test('pads UTF-8 Japanese payload to 4-byte boundary', () {
      final packet = OscSender.buildChatboxPacket('こんにちは', sendImmediately: false);
      expect(packet.length % 4, 0);
      expect(utf8.decode(packet.sublist(16, 19)), ',sF');
    });

    test('builds 4-byte padded OSC 1.0 packet for /chatbox/typing', () {
      final onPacket = OscSender.buildTypingPacket(true);
      expect(onPacket.length % 4, 0);
      // /chatbox/typing (15) + \0 = 16
      // ,T (2) + \0 + \0 = 4
      expect(onPacket.length, 20);
      expect(utf8.decode(onPacket.sublist(0, 15)), '/chatbox/typing');
      expect(onPacket[15], 0);
      expect(utf8.decode(onPacket.sublist(16, 18)), ',T');
      expect(onPacket.sublist(18, 20), [0, 0]);

      final offPacket = OscSender.buildTypingPacket(false);
      expect(offPacket.length, 20);
      expect(utf8.decode(offPacket.sublist(16, 18)), ',F');
    });
  });

  group('KanjiConverter', () {
    test('parses multi-segment Google CGI JSON response', () {
      const json =
          '[["きょうは",["今日は","京は"]],["いいてんき",["いい天気","良い天気"]]]';
      final result = KanjiConverter.parseResponse(
        json,
        fallback: 'きょうはいいてんき',
      );
      expect(result.first, '今日はいい天気');
      expect(result, contains('京はいい天気'));
      expect(result, contains('きょうはいいてんき'));
    });
  });

  group('KanaKeyPanel widget tests', () {
    testWidgets('supports layout switching, tenkey cycling, candidates, and send',
        (tester) async {
      tester.view.physicalSize = const Size(1024, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      String? sentOsc;
      String? copiedText;
      final typingEvents = <bool>[];

      await tester.pumpWidget(
        MaterialApp(
          home: KanaKeyPanel(
            candidateFetcher: (query) async => ['今日', '京', query],
            oscSender: (text) async => sentOsc = text,
            typingSender: (isTyping) async => typingEvents.add(isTyping),
            clipboardWriter: (text) async => copiedText = text,
            enableRemoteServer: false,
          ),
        ),
      );

      // Switch to Tenkey layout
      await tester.tap(find.text('テンキー'));
      await tester.pumpAndSettle();
      expect(find.text('゛゜小'), findsOneWidget);

      // Tap 'あ' twice -> 'い', then '゛゜小' -> 'ぃ'
      final tenkeyA = find.descendant(
        of: find.byType(TenkeyKeyboard),
        matching: find.text('あ'),
      );
      await tester.tap(tenkeyA);
      await tester.pump();
      await tester.tap(tenkeyA);
      await tester.pump();
      await tester.tap(find.text('゛゜小'));
      await tester.pumpAndSettle();

      // Candidate chip '今日' should appear
      expect(find.text('今日'), findsOneWidget);
      expect(typingEvents, [true]);
      await tester.tap(find.text('今日'));
      await tester.pump();
      expect(typingEvents, [true, false]);

      // Tap Send (Icons.send)
      await tester.tap(find.byIcon(Icons.send));
      await tester.pumpAndSettle();

      expect(sentOsc, '今日');
      expect(copiedText, '今日');

      // Tap Clear All (Icons.close)
      await tester.tap(find.byIcon(Icons.close));
      await tester.pump();
      expect(find.textContaining('今日'), findsNothing);
    });

    testWidgets('collapses to compact mode on physical key down', (tester) async {
      tester.view.physicalSize = const Size(1024, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: KanaKeyPanel(
            candidateFetcher: (query) async => [query],
            oscSender: (_) async {},
            clipboardWriter: (_) async {},
            enableRemoteServer: false,
          ),
        ),
      );

      // QWERTY keys are initially visible
      expect(find.text('無変換'), findsOneWidget);

      // Simulate physical key press
      await tester.sendKeyDownEvent(LogicalKeyboardKey.keyA);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.keyA);
      await tester.pumpAndSettle();

      // Software keyboard drawer collapses
      expect(find.text('無変換'), findsNothing);
    });
  });
}
