import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Built-in HTTP + WebSocket server on port 8080 for smartphone remote input.
class RemoteInputServer {
  RemoteInputServer({
    required this.onTyping,
    required this.onSubmit,
    this.port = 8080,
  });

  final Future<void> Function(bool active) onTyping;
  final Future<void> Function(String text) onSubmit;
  final int port;

  HttpServer? _server;
  final Set<WebSocket> _clients = {};
  String? _lanIp;

  int get boundPort => _server?.port ?? port;
  String? get lanIp => _lanIp;
  String? get url => _lanIp != null ? 'http://$_lanIp:$boundPort' : null;

  /// Resolves the device's LAN IPv4 address via [NetworkInterface.list].
  static Future<String?> resolveLanIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      String? fallback;
      for (final interface in interfaces) {
        for (final addr in interface.addresses) {
          final ip = addr.address;
          if (_isPrivateLanIp(ip)) return ip;
          fallback ??= ip;
        }
      }
      return fallback;
    } catch (_) {
      return null;
    }
  }

  static bool _isPrivateLanIp(String ip) {
    if (ip.startsWith('192.168.') || ip.startsWith('10.')) return true;
    if (ip.startsWith('172.')) {
      final parts = ip.split('.');
      if (parts.length >= 2) {
        final second = int.tryParse(parts[1]);
        if (second != null && second >= 16 && second <= 31) return true;
      }
    }
    return false;
  }

  /// Starts the HTTP + WebSocket server and returns the resolved URL if any.
  Future<String?> start() async {
    _lanIp = await resolveLanIp();
    _server = await HttpServer.bind(
      InternetAddress.anyIPv4,
      port,
      shared: true,
    );
    _server!.listen(_handleRequest);
    return url;
  }

  Future<void> _handleRequest(HttpRequest request) async {
    if (request.uri.path == '/ws' &&
        WebSocketTransformer.isUpgradeRequest(request)) {
      final socket = await WebSocketTransformer.upgrade(request);
      _clients.add(socket);
      socket.listen(
        (data) => unawaited(_handleWebSocketMessage(socket, data)),
        onDone: () => _clients.remove(socket),
        onError: (_) => _clients.remove(socket),
      );
      return;
    }

    if (request.uri.path == '/' && request.method == 'GET') {
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.html
        ..write(_remoteHtml)
        ..close();
      return;
    }

    request.response
      ..statusCode = HttpStatus.notFound
      ..write('Not Found')
      ..close();
  }

  Future<void> _handleWebSocketMessage(WebSocket socket, dynamic raw) async {
    if (raw is! String) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;

      final type = decoded['type'];
      if (type == 'typing') {
        final active = decoded['active'] == true;
        await onTyping(active);
      } else if (type == 'submit') {
        final text = (decoded['text'] as String?)?.trim() ?? '';
        if (text.isNotEmpty) {
          await onSubmit(text);
          if (socket.readyState == WebSocket.open) {
            socket.add(jsonEncode({'status': 'ok', 'sent': text}));
          }
        }
      }
    } catch (_) {
      // Ignore malformed client payloads.
    }
  }

  Future<void> stop() async {
    for (final client in _clients.toList()) {
      await client.close();
    }
    _clients.clear();
    await _server?.close(force: true);
    _server = null;
  }

  static const String _remoteHtml = '''<!DOCTYPE html>
<html lang="ja">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<title>KanaKey Remote</title>
<style>
  :root {
    --bg: #0A0021;
    --surface: #1A103C;
    --border: #312266;
    --accent: #7C4DFF;
    --text: #F1F5F9;
    --muted: #9E94C2;
  }
  * { box-sizing: border-box; }
  body {
    margin: 0;
    padding: 16px;
    background: var(--bg);
    color: var(--text);
    font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    display: flex;
    flex-direction: column;
    min-height: 100dvh;
    gap: 12px;
  }
  .status-bar {
    display: flex;
    justify-content: space-between;
    align-items: center;
    font-size: 13px;
    color: var(--muted);
  }
  .badge {
    padding: 4px 10px;
    border-radius: 999px;
    background: var(--surface);
    border: 1px solid var(--border);
  }
  .badge.ok { border-color: var(--accent); color: #D1C4E9; }
  textarea {
    flex: 1;
    min-height: 180px;
    width: 100%;
    padding: 16px;
    border-radius: 16px;
    border: 1px solid var(--border);
    background: var(--surface);
    color: var(--text);
    font-size: 20px;
    line-height: 1.5;
    resize: none;
    outline: none;
  }
  textarea:focus { border-color: var(--accent); }
  .actions {
    display: flex;
    gap: 10px;
  }
  button {
    height: 56px;
    border-radius: 14px;
    border: 1px solid var(--border);
    font-size: 16px;
    font-weight: 700;
    cursor: pointer;
    color: var(--text);
    background: var(--surface);
  }
  #clearBtn { width: 88px; }
  #sendBtn {
    flex: 1;
    background: var(--accent);
    border-color: var(--accent);
  }
</style>
</head>
<body>
  <div class="status-bar">
    <span id="connBadge" class="badge">接続中...</span>
    <span id="feedback">音声入力・フリック対応</span>
  </div>
  <textarea id="input" placeholder="ここに入力（音声入力・フリック）" autofocus></textarea>
  <div class="actions">
    <button id="clearBtn" type="button">消去</button>
    <button id="sendBtn" type="button">VRChatへ送信</button>
  </div>
<script>
(() => {
  const input = document.getElementById('input');
  const sendBtn = document.getElementById('sendBtn');
  const clearBtn = document.getElementById('clearBtn');
  const connBadge = document.getElementById('connBadge');
  const feedback = document.getElementById('feedback');

  let ws = null;
  let typingTimer = null;
  let isTyping = false;

  function connect() {
    const proto = location.protocol === 'https:' ? 'wss:' : 'ws:';
    ws = new WebSocket(proto + '//' + location.host + '/ws');
    ws.onopen = () => {
      connBadge.textContent = '接続済み';
      connBadge.classList.add('ok');
    };
    ws.onmessage = (ev) => {
      try {
        const msg = JSON.parse(ev.data);
        if (msg.status === 'ok') {
          feedback.textContent = '送信完了: ' + msg.sent;
        }
      } catch (_) {}
    };
    ws.onclose = () => {
      connBadge.textContent = '再接続中...';
      connBadge.classList.remove('ok');
      setTimeout(connect, 2000);
    };
    ws.onerror = () => ws.close();
  }

  function sendJson(obj) {
    if (ws && ws.readyState === WebSocket.OPEN) {
      ws.send(JSON.stringify(obj));
    }
  }

  function setTyping(active) {
    if (isTyping !== active) {
      isTyping = active;
      sendJson({ type: 'typing', active });
    }
    clearTimeout(typingTimer);
    if (active) {
      typingTimer = setTimeout(() => setTyping(false), 3000);
    }
  }

  input.addEventListener('input', () => {
    setTyping(input.value.trim().length > 0);
  });

  function submitText() {
    const text = input.value.trim();
    if (!text) return;
    sendJson({ type: 'submit', text });
    setTyping(false);
    input.value = '';
    input.focus();
  }

  sendBtn.addEventListener('click', submitText);
  clearBtn.addEventListener('click', () => {
    input.value = '';
    setTyping(false);
    input.focus();
  });
  input.addEventListener('keydown', (e) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault();
      submitText();
    }
  });

  connect();
})();
</script>
</body>
</html>''';
}
