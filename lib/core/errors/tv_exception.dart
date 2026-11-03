/// Base type for every error surfaced to the user by a TV controller.
///
/// [title] is a short headline ("TV not responding"); [message] says what
/// happened and what to try, in words meant for the person holding the phone.
sealed class TvException implements Exception {
  const TvException(this.message, {this._title});

  final String message;
  final String? _title;

  String get title => _title ?? defaultTitle;

  String get defaultTitle;

  @override
  String toString() => message;
}

/// The TV could not be reached over the network.
final class TvUnreachableException extends TvException {
  const TvUnreachableException(String host)
    : super(
        "Couldn't reach the TV at $host. Make sure it's switched on and "
        'connected to the same Wi-Fi as this device.',
      );

  @override
  String get defaultTitle => 'TV not responding';
}

/// The phone is not connected to a local network at all.
final class NoLocalNetworkException extends TvException {
  const NoLocalNetworkException()
    : super(
        'This device isn\'t on a Wi-Fi network. Join the same Wi-Fi as your '
        'TV, then try again.',
      );

  @override
  String get defaultTitle => 'Not connected to Wi-Fi';
}

/// Pairing was rejected, cancelled or failed.
final class TvPairingException extends TvException {
  const TvPairingException(super.message, {super.title});

  @override
  String get defaultTitle => "Pairing didn't finish";
}

/// The TV answered with something the driver did not expect.
final class TvProtocolException extends TvException {
  const TvProtocolException(super.message, {super.title});

  @override
  String get defaultTitle => 'Something went wrong';
}

/// The TV's platform cannot perform the requested action at all, so retrying
/// or reconnecting would not help.
final class TvUnsupportedException extends TvException {
  const TvUnsupportedException(super.message, {super.title});

  @override
  String get defaultTitle => 'Not available on this TV';
}
