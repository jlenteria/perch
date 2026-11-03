import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:perch/platforms/android_tv/protocol/messages.dart';
import 'package:perch/platforms/android_tv/protocol/protobuf.dart';

void main() {
  group('ProtoWriter / ProtoMessage', () {
    test('round-trips varints, strings and nested messages', () {
      final bytes =
          (ProtoWriter()
                ..varint(1, 300)
                ..string(2, 'hello')
                ..message(3, (m) => m.varint(1, 7)))
              .toBytes();

      final decoded = ProtoMessage.decode(bytes);
      expect(decoded.varint(1), 300);
      expect(String.fromCharCodes(decoded.bytes(2)!), 'hello');
      expect(decoded.message(3)!.varint(1), 7);
      expect(decoded.has(4), isFalse);
    });

    test('encodes varints per the protobuf spec', () {
      // Field 1, value 150 -> 08 96 01 (example from the protobuf docs).
      expect((ProtoWriter()..varint(1, 150)).toBytes(), [0x08, 0x96, 0x01]);
    });

    test('rejects truncated input', () {
      expect(
        () => ProtoMessage.decode(Uint8List.fromList([0x12, 0x05, 0x61])),
        throwsFormatException,
      );
    });
  });

  group('RemoteMessages.appLinkLaunch', () {
    test('wraps the link in field 90 as one delimited frame', () {
      const link = 'https://www.youtube.com';
      final frames = DelimitedFrameDecoder().add(
        RemoteMessages.appLinkLaunch(link),
      );

      expect(frames, hasLength(1));
      final request = ProtoMessage.decode(
        frames.single,
      ).message(RemoteMessages.fieldAppLinkLaunch);
      expect(String.fromCharCodes(request!.bytes(1)!), link);
    });
  });

  group('DelimitedFrameDecoder', () {
    final first = (ProtoWriter()..varint(1, 1)).toDelimitedBytes();
    final second = (ProtoWriter()..string(2, 'x' * 200)).toDelimitedBytes();

    test('splits multiple frames delivered in one chunk', () {
      final frames = DelimitedFrameDecoder().add([...first, ...second]);
      expect(frames, hasLength(2));
      expect(ProtoMessage.decode(frames[1]).bytes(2), hasLength(200));
    });

    test('reassembles frames split across chunks', () {
      final decoder = DelimitedFrameDecoder();
      final all = [...first, ...second];

      final received = <Uint8List>[];
      for (var i = 0; i < all.length; i += 3) {
        received.addAll(
          decoder.add(all.sublist(i, (i + 3).clamp(0, all.length))),
        );
      }
      expect(received, hasLength(2));
    });
  });

  group('RemoteMessages', () {
    test('keyPress encodes a short press of the key code', () {
      final frame = DelimitedFrameDecoder()
          .add(RemoteMessages.keyPress(24))
          .single;
      final inject = ProtoMessage.decode(
        frame,
      ).message(RemoteMessages.fieldKeyInject)!;

      expect(inject.varint(1), 24);
      expect(inject.varint(2), 3);
    });

    test('pingValueOf reads the ping request value', () {
      final ping =
          (ProtoWriter()..message(
                RemoteMessages.fieldPingRequest,
                (p) => p.varint(1, 42),
              ))
              .toBytes();
      expect(RemoteMessages.pingValueOf(ProtoMessage.decode(ping)), 42);
    });
  });
}
