import 'dart:convert';

/// A TV input the user can switch to, e.g. "HDMI 1" or "Live TV".
class TvSource {
  const TvSource({required this.id, required this.name, this.hasSignal});

  factory TvSource.fromJson(Map<Object?, Object?> json) => TvSource(
    id: '${json['sourceid']}',
    name: (json['displayname'] ?? json['sourcename']) as String,
    hasSignal: switch (json['is_signal']) {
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
    final Object? decoded;
    try {
      decoded = jsonDecode(payload);
    } on FormatException {
      return const [];
    }

    final entries = _sourceList(decoded);
    if (entries == null) return const [];

    return [
      for (final entry in entries)
        if (entry case Map<Object?, Object?>() when _isSource(entry))
          TvSource.fromJson(entry),
    ];
  }

  static const _listKeys = ['sourcelist', 'sourceList', 'sources'];

  static bool _isSource(Map<Object?, Object?> entry) {
    if (!entry.containsKey('sourceid')) return false;
    final name = entry['displayname'] ?? entry['sourcename'];
    return name is String && name.isNotEmpty;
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
