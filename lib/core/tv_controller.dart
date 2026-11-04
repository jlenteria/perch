import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'errors/tv_exception.dart';
import 'models/remote_key.dart';
import 'models/tv_app.dart';
import 'models/tv_device.dart';
import 'models/tv_source.dart';

enum ConnectionStatus { disconnected, connecting, pairing, connected, failed }

/// Asks the user for the code shown on the TV. Returns null if cancelled.
typedef PairingCodeProvider = Future<String?> Function();

/// Connection lifecycle shared by every platform driver.
///
/// Subclasses implement [openConnection], [transmit] and [closeConnection];
/// this class owns status tracking, concurrent-connect protection and error
/// normalisation so that every driver behaves the same towards the UI.
abstract class TvController {
  TvController(TvDevice device) : _device = device;

  TvDevice _device;
  TvDevice get device => _device;

  final ValueNotifier<ConnectionStatus> status = ValueNotifier(
    ConnectionStatus.disconnected,
  );

  TvException? _error;
  TvException? get error => _error;

  /// Notified when the device changes (e.g. a pairing credential was issued)
  /// so it can be persisted.
  ValueChanged<TvDevice>? onDeviceChanged;

  /// Required by platforms that pair with a code shown on the TV.
  PairingCodeProvider? pairingCodeProvider;

  Future<void>? _pendingConnect;
  bool _disposed = false;
  int _attempts = 0;

  bool get isConnected => status.value == ConnectionStatus.connected;

  /// Whether an attempt to open the connection is running, so no second one
  /// should be started on top of it.
  bool get isConnecting => status.value == ConnectionStatus.connecting;

  /// Whether the running attempt is a re-attempt rather than this session's
  /// first, so the UI can say "Reconnecting" instead of "Connecting".
  ///
  /// This counts calls to [connect] and nothing else. Retries a driver performs
  /// inside a single [openConnection] - Samsung and LG walking through their
  /// ports, Android TV pairing and then opening again - are still one attempt.
  /// It is also false while a driver reports [ConnectionStatus.pairing], which
  /// has a more actionable message of its own.
  bool get isRetrying => isConnecting && _attempts > 1;

  Future<void> connect() {
    if (isConnected) return Future.value();
    return _pendingConnect ??= _connect().whenComplete(
      () => _pendingConnect = null,
    );
  }

  Future<void> _connect() async {
    _attempts++;
    _setStatus(ConnectionStatus.connecting);
    try {
      await openConnection();
      // Kept until an attempt succeeds: the UI explains a retry with the
      // failure it is retrying, so clearing it here would leave it nameless.
      _error = null;
      _setStatus(ConnectionStatus.connected);
    } catch (e, stackTrace) {
      await _safeClose();
      _error = _normalise(e);
      developer.log(
        'Connect failed',
        name: 'TvController',
        error: e,
        stackTrace: stackTrace,
      );
      _setStatus(ConnectionStatus.failed);
    }
  }

  /// Sends [key], connecting first if needed. Throws [TvException] on failure.
  Future<void> sendKey(RemoteKey key) async {
    // Checked before connecting: an unsupported button must not go through the
    // failure path below, which would close a healthy session.
    if (!supportsKey(key)) {
      throw TvUnsupportedException(
        "The ${key.label} button isn't available on ${device.name}. "
        "${device.platform.defaultDeviceName} models don't offer it over the "
        'network.',
        title: '${key.label} not available',
      );
    }
    await _perform(() => transmit(key));
  }

  /// Opens [app] on the TV, connecting first if needed. Throws [TvException]
  /// on failure, including when the platform cannot launch apps.
  Future<void> openApp(TvApp app) async {
    if (!supportsApp(app)) {
      throw TvUnsupportedException(
        "Perch can't open ${app.label} on ${device.name}. Open it with the "
        "TV's own remote instead.",
        title: "Can't open ${app.label}",
      );
    }
    await _perform(() => launchApp(app));
  }

  /// Runs [command] on an open connection. A failed command closes the
  /// transport, so the next one starts from a fresh session.
  Future<T> _perform<T>(Future<T> Function() command) async {
    await connect();
    if (!isConnected) throw _error ?? TvUnreachableException(device.host);
    try {
      return await command();
    } on TvUnsupportedException {
      // The TV answered, it just cannot do this (e.g. the app is missing),
      // so the session is still good.
      rethrow;
    } catch (e, stackTrace) {
      developer.log(
        'Command failed',
        name: 'TvController',
        error: e,
        stackTrace: stackTrace,
      );
      await _safeClose();
      _error = _normalise(e);
      _setStatus(ConnectionStatus.failed);
      throw _error!;
    }
  }

  Future<void> disconnect() async {
    await _safeClose();
    _setStatus(ConnectionStatus.disconnected);
  }

  @mustCallSuper
  Future<void> dispose() async {
    await _safeClose();
    _disposed = true;
    status.dispose();
  }

  /// Whether this platform can receive [key]. Drivers override this from their
  /// own key table so support and mapping cannot drift apart.
  bool supportsKey(RemoteKey key) => true;

  /// Whether the TV publishes a list of inputs to choose from, as opposed to a
  /// single source key.
  bool get supportsSources => false;

  /// The TV's inputs, connecting first if needed. Throws [TvException] on
  /// failure, including when the platform has no list to read.
  Future<List<TvSource>> getSources() async {
    // Checked before connecting, like a button the TV does not have: a platform
    // that shares no list should say so without opening a socket to find out.
    if (!supportsSources) throw _noSources();
    return _perform(fetchSources);
  }

  /// Makes [source] the active input, connecting first if needed.
  Future<void> chooseSource(TvSource source) async {
    if (!supportsSources) throw _noSources();
    await _perform(() => selectSource(source));
  }

  /// Reads the input list from the TV. Only called when [supportsSources].
  @protected
  Future<List<TvSource>> fetchSources() async => throw _noSources();

  /// Tells the TV to switch to [source]. Only called when [supportsSources].
  @protected
  Future<void> selectSource(TvSource source) async => throw _noSources();

  /// Whether this platform can open [app] directly. Opt-in, like sources.
  bool supportsApp(TvApp app) => false;

  /// Sends the launch request for [app]. Only called when [supportsApp].
  @protected
  Future<void> launchApp(TvApp app) async => throw TvUnsupportedException(
    "Perch can't open ${app.label} on ${device.name}.",
    title: "Can't open ${app.label}",
  );

  Never _noSources() => throw TvUnsupportedException(
    "${device.name} doesn't share its list of inputs. Use the Input button on "
    "the TV's own remote instead.",
    title: 'Inputs not available',
  );

  /// Establishes the connection. Must complete only once commands can be sent.
  @protected
  Future<void> openConnection();

  @protected
  Future<void> transmit(RemoteKey key);

  /// Releases all resources. Must be safe to call multiple times.
  @protected
  Future<void> closeConnection();

  /// Lets drivers report intermediate states such as [ConnectionStatus.pairing].
  @protected
  void reportStatus(ConnectionStatus value) => _setStatus(value);

  /// To be called by drivers when the TV drops an established connection.
  @protected
  void reportConnectionLost() {
    if (isConnected) _setStatus(ConnectionStatus.disconnected);
  }

  @protected
  void updateDevice(TvDevice updated) {
    if (updated == _device) return;
    _device = updated;
    onDeviceChanged?.call(updated);
  }

  void _setStatus(ConnectionStatus value) {
    if (!_disposed) status.value = value;
  }

  Future<void> _safeClose() async {
    try {
      await closeConnection();
    } catch (e) {
      developer.log('Close failed', name: 'TvController', error: e);
    }
  }

  TvException _normalise(Object error) => switch (error) {
    TvException() => error,
    SocketException() ||
    TimeoutException() => TvUnreachableException(device.host),
    HttpException() || FormatException() => TvProtocolException(
      'The device at ${device.host} answered, but not like a '
      '${device.platform.defaultDeviceName}. Check that you picked the right '
      'TV type for it.',
      title: 'Unexpected response',
    ),
    TlsException() => TvPairingException(
      "${device.name} didn't accept the secure connection. Reconnect to pair "
      'again.',
      title: 'Secure connection refused',
    ),
    // The raw error is logged where it is caught; the user gets a sentence.
    _ => TvProtocolException(
      'Something went wrong while talking to ${device.name}. Try again, or '
      'tap Reconnect.',
    ),
  };
}
