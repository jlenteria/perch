import 'dart:typed_data';

import 'protobuf.dart';

/// Builders and field numbers for `pairingmessage.proto` (port 6467).
abstract final class PairingMessages {
  static const statusOk = 200;
  static const statusBadSecret = 402;

  static const _protocolVersion = 2;
  static const _serviceName = 'atvremote';

  // PairingMessage fields
  static const _fieldProtocolVersion = 1;
  static const _fieldStatus = 2;
  static const _fieldRequest = 10;
  static const _fieldOption = 20;
  static const _fieldConfiguration = 30;
  static const _fieldSecret = 40;

  // Enum values
  static const _encodingHexadecimal = 3;
  static const _roleInput = 1;

  /// The TV shows a 6 character hexadecimal code.
  static const codeLength = 6;

  static Uint8List request(String clientName) => _envelope(
    (w) => w.message(
      _fieldRequest,
      (r) => r
        ..string(1, _serviceName)
        ..string(2, clientName),
    ),
  );

  /// We take the "input" role: the TV displays a code and the user types it.
  static Uint8List option() => _envelope(
    (w) => w.message(
      _fieldOption,
      (o) => o
        ..message(1, _hexEncoding)
        ..varint(3, _roleInput),
    ),
  );

  static Uint8List configuration() => _envelope(
    (w) => w.message(
      _fieldConfiguration,
      (c) => c
        ..message(1, _hexEncoding)
        ..varint(2, _roleInput),
    ),
  );

  static Uint8List secret(List<int> secret) =>
      _envelope((w) => w.message(_fieldSecret, (s) => s.bytes(1, secret)));

  static int statusOf(ProtoMessage message) =>
      message.varint(_fieldStatus) ?? 0;

  static void _hexEncoding(ProtoWriter w) => w
    ..varint(1, _encodingHexadecimal)
    ..varint(2, codeLength);

  static Uint8List _envelope(void Function(ProtoWriter) body) {
    final writer = ProtoWriter()
      ..varint(_fieldProtocolVersion, _protocolVersion)
      ..varint(_fieldStatus, statusOk);
    body(writer);
    return writer.toDelimitedBytes();
  }
}

/// Builders and field numbers for `remotemessage.proto` (port 6466).
abstract final class RemoteMessages {
  static const fieldConfigure = 1;
  static const fieldSetActive = 2;
  static const fieldError = 3;
  static const fieldPingRequest = 8;
  static const fieldPingResponse = 9;
  static const fieldKeyInject = 10;
  static const fieldStart = 40;
  static const fieldAppLinkLaunch = 90;

  /// Feature bitmask advertised by the official Android TV remote app.
  static const _supportedFeatures = 622;
  static const _directionShortPress = 3;

  static Uint8List configure({required String model, required String vendor}) {
    return (ProtoWriter()..message(
          fieldConfigure,
          (c) => c
            ..varint(1, _supportedFeatures)
            ..message(
              2,
              (d) => d
                ..string(1, model)
                ..string(2, vendor)
                ..varint(3, 1)
                ..string(4, '1')
                ..string(5, 'atvremote')
                ..string(6, '1.0.0'),
            ),
        ))
        .toDelimitedBytes();
  }

  static Uint8List setActive() =>
      (ProtoWriter()
            ..message(fieldSetActive, (a) => a.varint(1, _supportedFeatures)))
          .toDelimitedBytes();

  static Uint8List pingResponse(int value) =>
      (ProtoWriter()..message(fieldPingResponse, (p) => p.varint(1, value)))
          .toDelimitedBytes();

  static int pingValueOf(ProtoMessage message) =>
      message.message(fieldPingRequest)?.varint(1) ?? 0;

  static Uint8List keyPress(int androidKeyCode) =>
      (ProtoWriter()..message(
            fieldKeyInject,
            (k) => k
              ..varint(1, androidKeyCode)
              ..varint(2, _directionShortPress),
          ))
          .toDelimitedBytes();

  /// Asks the TV to open [appLink], a deep link or URL the target app handles,
  /// the same request Google's own remote sends for its app shortcuts.
  static Uint8List appLinkLaunch(String appLink) =>
      (ProtoWriter()..message(fieldAppLinkLaunch, (l) => l.string(1, appLink)))
          .toDelimitedBytes();
}
