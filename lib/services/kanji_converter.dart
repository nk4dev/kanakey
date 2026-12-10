import 'dart:convert';
import 'dart:io';

/// Asynchronous Kanji conversion client using Google Japanese Input CGI API.
class KanjiConverter {
  KanjiConverter({this.httpClient});

  final HttpClient? httpClient;

  /// Fetches conversion candidates for [hiragana].
  ///
  /// Always includes [hiragana] itself as a fallback candidate if conversion
  /// fails or returns empty.
  Future<List<String>> fetchCandidates(String hiragana) async {
    if (hiragana.isEmpty) return const [];

    final client = httpClient ?? HttpClient();
    client.connectionTimeout = const Duration(seconds: 4);
    try {
      final uri = Uri.https(
        'www.google.com',
        '/transliterate',
        <String, String>{
          'langpair': 'ja-Hira|ja',
          'text': hiragana,
        },
      );
      final request = await client.getUrl(uri);
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        return [hiragana];
      }
      final body = await response.transform(utf8.decoder).join();
      return parseResponse(body, fallback: hiragana);
    } catch (_) {
      return [hiragana];
    } finally {
      if (httpClient == null) {
        client.close(force: true);
      }
    }
  }

  /// Parses the Google CGI JSON response into a deduplicated candidate list.
  static List<String> parseResponse(String body, {required String fallback}) {
    final decoded = jsonDecode(body);
    if (decoded is! List || decoded.isEmpty) {
      return [fallback];
    }

    final segmentCandidates = <List<String>>[];
    for (final entry in decoded) {
      if (entry is List && entry.length >= 2 && entry[1] is List) {
        final options = (entry[1] as List).whereType<String>().toList();
        if (options.isNotEmpty) {
          segmentCandidates.add(options);
        }
      }
    }

    if (segmentCandidates.isEmpty) {
      return [fallback];
    }

    final results = <String>[];
    void addUnique(String value) {
      if (value.isNotEmpty && !results.contains(value)) {
        results.add(value);
      }
    }

    if (segmentCandidates.length == 1) {
      for (final option in segmentCandidates.first) {
        addUnique(option);
      }
    } else {
      // Primary combined candidate (first option of each segment).
      final topCombined = segmentCandidates.map((s) => s.first).join();
      addUnique(topCombined);

      // Alternative combinations by varying one segment at a time.
      for (var segIdx = 0; segIdx < segmentCandidates.length; segIdx++) {
        final options = segmentCandidates[segIdx];
        for (var optIdx = 1; optIdx < options.length; optIdx++) {
          final buffer = StringBuffer();
          for (var i = 0; i < segmentCandidates.length; i++) {
            buffer.write(i == segIdx ? options[optIdx] : segmentCandidates[i].first);
          }
          addUnique(buffer.toString());
        }
      }
    }

    addUnique(fallback);
    return results;
  }
}
