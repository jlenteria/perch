import 'dart:convert';

/// A TV input the user can switch to, e.g. "HDMI 1" or "Live TV".
class TvSource {
  const TvSource({required this.id, required this.name, this.hasSignal});

  factory TvSource.fromJson(Map<Object?, Object?> json) => TvSource(
    id: '${_first(json, _idKeys)}',
    name: _name(json)!,
    hasSignal: switch (json['is_signal'] ?? json['isSignal']) {
      '1' || 1 || true => true,
      '0' || 0 || false => false,
      _ => null,
    },
  );

  /// Identifier the TV expects in a change-source request.
  final String id;

  final String name;

  /// Whether the TV sees a live signal on this input, when it says so. VIDAA
  /// reports `is_signal` per source; null means the TV did not tell.
  final bool? hasSignal;

  /// Parses a `ui_service/data/sourcelist` reply.
  ///
  /// Firmware answers with either a flat array of sources or a wrapper object
  /// carrying a `sourcelist` array next to the current source; the wrapper is
  /// unwrapped so the current input isn't listed twice. Anything unrecognised
  /// yields an empty list, which lets the picker say "no sources" instead of
  /// showing a partial or garbled list.
  static List<TvSource> parse(String payload) {
    final entries = _sourceList(_decode(payload));
    if (entries == null) return const [];

    return [
      for (final entry in entries)
        if (entry case Map<Object?, Object?>() when _isSource(entry))
          TvSource.fromJson(entry),
    ];
  }

  static const _listKeys = ['sourcelist', 'sourceList', 'sources'];

  static const _idKeys = ['sourceid', 'sourceId'];

  /// Display names win, but firmware sends an empty one for inputs the user
  /// never renamed, so blanks fall through to the internal name.
  static const _nameKeys = [
    'displayname',
    'displayName',
    'sourcename',
    'sourceName',
  ];

  /// Some firmware sends the list as a JSON-encoded string, so string results
  /// are decoded again.
  static Object? _decode(String payload) {
    Object? decoded = payload;
    for (var depth = 0; depth < 3 && decoded is String; depth++) {
      try {
        decoded = jsonDecode(decoded);
      } on FormatException {
        return null;
      }
    }
    return decoded;
  }

  static Object? _first(Map<Object?, Object?> entry, List<String> keys) {
    for (final key in keys) {
      final value = entry[key];
      if (value != null) return value;
    }
    return null;
  }

  static String? _name(Map<Object?, Object?> entry) {
    for (final key in _nameKeys) {
      final value = entry[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }

  static bool _isSource(Map<Object?, Object?> entry) {
    final id = _first(entry, _idKeys);
    return id != null && '$id'.isNotEmpty && _name(entry) != null;
  }

  /// Depth-first search for the array of source entries.
  static List<Object?>? _sourceList(Object? node) {
    if (node is Map<Object?, Object?>) {
      for (final key in _listKeys) {
        final value = node[key];
        if (value is List<Object?>) return value;
      }
      for (final value in node.values) {
        final found = _sourceList(value);
        if (found != null) return found;
      }
      return null;
    }
    if (node is List<Object?>) {
      if (node.any((e) => e is Map<Object?, Object?> && _isSource(e))) {
        return node;
      }
      for (final child in node) {
        final found = _sourceList(child);
        if (found != null) return found;
      }
      return node;
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is TvSource &&
      other.id == id &&
      other.name == name &&
      other.hasSignal == hasSignal;

  @override
  int get hashCode => Object.hash(id, name, hasSignal);

  @override
  String toString() => 'TvSource($id, $name)';
}
