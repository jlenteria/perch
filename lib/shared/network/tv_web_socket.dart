import 'dart:io';

/// Opens a WebSocket to a TV on the local network.
///
/// TVs use self-signed certificates on their secure ports, so certificate
/// validation is intentionally disabled. Never use this for internet hosts.
Future<WebSocket> connectTvWebSocket(
  Uri uri, {
  Duration timeout = const Duration(seconds: 5),
}) {
  final client = HttpClient()
    ..connectionTimeout = timeout
    ..badCertificateCallback = (_, _, _) => true;
  return WebSocket.connect(
    uri.toString(),
    customClient: client,
  ).timeout(timeout);
}
