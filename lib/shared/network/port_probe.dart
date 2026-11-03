import 'dart:io';

/// Returns true if a TCP connection to [host]:[port] can be opened.
Future<bool> isPortOpen(
  String host,
  int port, {
  Duration timeout = const Duration(milliseconds: 600),
}) async {
  try {
    final socket = await Socket.connect(host, port, timeout: timeout);
    socket.destroy();
    return true;
  } on SocketException {
    return false;
  }
}
