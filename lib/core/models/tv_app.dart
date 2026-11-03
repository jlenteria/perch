/// Streaming apps the remote can open directly. Each platform driver maps
/// these to its own app identifier or deep link.
enum TvApp {
  netflix(label: 'Netflix'),
  youtube(label: 'YouTube');

  const TvApp({required this.label});

  final String label;
}
