import 'dart:convert';
import 'dart:io';

/// Performs a GET request and returns the body, or throws [HttpException]
/// for non-2xx responses.
Future<String> httpGetText(
  Uri uri, {
  Duration timeout = const Duration(seconds: 2),
}) async {
  final client = HttpClient()..connectionTimeout = timeout;
  try {
    final request = await client.getUrl(uri);
    final response = await request.close().timeout(timeout);
    final body = await response.transform(utf8.decoder).join().timeout(timeout);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}', uri: uri);
    }
    return body;
  } finally {
    client.close(force: true);
  }
}

/// Like [httpGetText] but returns null on any failure. Used for optional
/// metadata such as friendly device names.
Future<String?> tryHttpGetText(Uri uri) async {
  try {
    return await httpGetText(uri);
  } on Exception {
    return null;
  }
}
