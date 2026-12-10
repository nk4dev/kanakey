import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kanakey/remote_input_server.dart';

void main() {
  test('RemoteInputServer serves HTML and handles WebSocket typing/submit',
      () async {
    final typingEvents = <bool>[];
    final submitted = <String>[];

    final server = RemoteInputServer(
      port: 0,
      onTyping: (active) async => typingEvents.add(active),
      onSubmit: (text) async => submitted.add(text),
    );
    await server.start();
    addTearDown(server.stop);

    final client = HttpClient();
    addTearDown(() => client.close(force: true));

    final req = await client.get('127.0.0.1', server.boundPort, '/');
    final res = await req.close();
    expect(res.statusCode, HttpStatus.ok);
    final html = await res.transform(utf8.decoder).join();
    expect(html, contains('/ws'));
    expect(html, contains('setTimeout(connect, 2000)'));

    final ws = await WebSocket.connect(
      'ws://127.0.0.1:${server.boundPort}/ws',
    );
    addTearDown(ws.close);

    ws.add(jsonEncode({'type': 'typing', 'active': true}));
    ws.add(jsonEncode({'type': 'submit', 'text': 'こんにちは'}));

    final replyRaw = await ws.first as String;
    final reply = jsonDecode(replyRaw) as Map<String, dynamic>;
    expect(reply['status'], 'ok');
    expect(reply['sent'], 'こんにちは');
    expect(typingEvents, [true]);
    expect(submitted, ['こんにちは']);
  });
}
