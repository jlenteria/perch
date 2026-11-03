import 'dart:convert';
import 'dart:typed_data';

/// Minimal protobuf wire-format codec covering what the Android TV Remote
/// protocol uses (varint and length-delimited fields). Avoids a protoc code
/// generation step for a handful of small messages.
class ProtoWriter {
  final _buffer = BytesBuilder(copy: false);

  void varint(int field, int value) {
    _writeVarint(_tag(field, _WireType.varint));
    _writeVarint(value);
  }

  void bytes(int field, List<int> value) {
    _writeVarint(_tag(field, _WireType.lengthDelimited));
    _writeVarint(value.length);
    _buffer.add(value);
  }

  void string(int field, String value) => bytes(field, utf8.encode(value));

  void message(int field, void Function(ProtoWriter writer) build) {
    final nested = ProtoWriter();
    build(nested);
    bytes(field, nested.toBytes());
  }

  Uint8List toBytes() => _buffer.toBytes();

  /// The message prefixed with its varint length, as framed on the wire.
  Uint8List toDelimitedBytes() {
    final body = toBytes();
    final framed = ProtoWriter().._writeVarint(body.length);
    framed._buffer.add(body);
    return framed.toBytes();
  }

  static int _tag(int field, _WireType type) => (field << 3) | type.id;

  void _writeVarint(int value) {
    var remaining = value;
    while (remaining >= 0x80) {
      _buffer.addByte((remaining & 0x7f) | 0x80);
      remaining >>= 7;
    }
    _buffer.addByte(remaining);
  }
}

/// A decoded message. Repeated fields keep only the last value, which is
/// sufficient for this protocol.
class ProtoMessage {
  ProtoMessage._(this._varints, this._lengthDelimited);

  factory ProtoMessage.decode(Uint8List data) {
    final varints = <int, int>{};
    final lengthDelimited = <int, Uint8List>{};
    final reader = _ByteReader(data);

    while (!reader.isAtEnd) {
      final tag = reader.readVarint();
      final field = tag >> 3;
      switch (_WireType.fromId(tag & 0x7)) {
        case _WireType.varint:
          varints[field] = reader.readVarint();
        case _WireType.lengthDelimited:
          lengthDelimited[field] = reader.readBytes(reader.readVarint());
        case _WireType.fixed64:
          reader.skip(8);
        case _WireType.fixed32:
          reader.skip(4);
      }
    }
    return ProtoMessage._(varints, lengthDelimited);
  }

  final Map<int, int> _varints;
  final Map<int, Uint8List> _lengthDelimited;

  bool has(int field) =>
      _varints.containsKey(field) || _lengthDelimited.containsKey(field);

  int? varint(int field) => _varints[field];

  Uint8List? bytes(int field) => _lengthDelimited[field];

  ProtoMessage? message(int field) {
    final data = _lengthDelimited[field];
    return data == null ? null : ProtoMessage.decode(data);
  }
}

/// Reassembles varint length-prefixed messages from arbitrary TCP chunks.
class DelimitedFrameDecoder {
  final _pending = BytesBuilder(copy: false);

  /// Adds [chunk] and returns every message completed by it.
  List<Uint8List> add(List<int> chunk) {
    _pending.add(chunk);
    final data = _pending.takeBytes();
    final frames = <Uint8List>[];
    var offset = 0;

    while (offset < data.length) {
      final header = _ByteReader(data, offset);
      final length = header.tryReadVarint();
      if (length == null || header.position + length > data.length) break;
      frames.add(
        Uint8List.sublistView(data, header.position, header.position + length),
      );
      offset = header.position + length;
    }

    if (offset < data.length) _pending.add(Uint8List.sublistView(data, offset));
    return frames;
  }
}

enum _WireType {
  varint(0),
  fixed64(1),
  lengthDelimited(2),
  fixed32(5);

  const _WireType(this.id);

  final int id;

  static _WireType fromId(int id) => values.firstWhere(
    (type) => type.id == id,
    orElse: () => throw FormatException('Unsupported protobuf wire type $id'),
  );
}

class _ByteReader {
  _ByteReader(this._data, [this.position = 0]);

  final Uint8List _data;
  int position;

  bool get isAtEnd => position >= _data.length;

  int readVarint() =>
      tryReadVarint() ?? (throw const FormatException('Truncated varint'));

  /// Returns null if the buffer ends before the varint does.
  int? tryReadVarint() {
    var result = 0;
    var shift = 0;
    while (position < _data.length) {
      final byte = _data[position++];
      result |= (byte & 0x7f) << shift;
      if (byte < 0x80) return result;
      shift += 7;
    }
    return null;
  }

  Uint8List readBytes(int length) {
    if (position + length > _data.length) {
      throw const FormatException('Truncated field');
    }
    final bytes = Uint8List.sublistView(_data, position, position + length);
    position += length;
    return bytes;
  }

  void skip(int count) => position += count;
}
