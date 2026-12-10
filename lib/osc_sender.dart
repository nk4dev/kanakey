import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Pure Dart OSC 1.0 UDP sender for VRChat `/chatbox/input` and `/chatbox/typing`.
class OscSender {
  OscSender._();

  static const String defaultHost = '127.0.0.1';
  static const int defaultPort = 9000;
  static const String chatboxAddress = '/chatbox/input';
  static const String typingAddress = '/chatbox/typing';

  /// Encodes a string as null-terminated UTF-8 padded to a 4-byte boundary.
  static Uint8List encodeOscString(String value) {
    final utf8Bytes = utf8.encode(value);
    final paddedLength = ((utf8Bytes.length + 1) + 3) & ~3;
    final buffer = Uint8List(paddedLength);
    buffer.setRange(0, utf8Bytes.length, utf8Bytes);
    return buffer;
  }

  /// Builds an OSC 1.0 packet for `/chatbox/input` with type tag `,sT` or `,sF`.
  static Uint8List buildChatboxPacket(
    String text, {
    bool sendImmediately = true,
  }) {
    final addressBytes = encodeOscString(chatboxAddress);
    final typeTagBytes = encodeOscString(sendImmediately ? ',sT' : ',sF');
    final textBytes = encodeOscString(text);

    final packet = BytesBuilder(copy: false)
      ..add(addressBytes)
      ..add(typeTagBytes)
      ..add(textBytes);
    return packet.toBytes();
  }

  /// Builds an OSC 1.0 packet for `/chatbox/typing` with type tag `,T` or `,F`.
  static Uint8List buildTypingPacket(bool isTyping) {
    final addressBytes = encodeOscString(typingAddress);
    final typeTagBytes = encodeOscString(isTyping ? ',T' : ',F');

    final packet = BytesBuilder(copy: false)
      ..add(addressBytes)
      ..add(typeTagBytes);
    return packet.toBytes();
  }

  static Future<void> _sendPacket(
    Uint8List packet, {
    required String host,
    required int port,
  }) async {
    final address = InternetAddress(host);
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    try {
      socket.send(packet, address, port);
    } finally {
      socket.close();
    }
  }

  /// Sends [text] to VRChat's local UDP OSC endpoint (`127.0.0.1:9000`).
  static Future<void> sendChatboxInput(
    String text, {
    String host = defaultHost,
    int port = defaultPort,
    bool sendImmediately = true,
  }) async {
    final packet = buildChatboxPacket(text, sendImmediately: sendImmediately);
    await _sendPacket(packet, host: host, port: port);
  }

  /// Sends `/chatbox/typing` indicator (`true` or `false`) to VRChat.
  static Future<void> sendChatboxTyping(
    bool isTyping, {
    String host = defaultHost,
    int port = defaultPort,
  }) async {
    final packet = buildTypingPacket(isTyping);
    await _sendPacket(packet, host: host, port: port);
  }
}
