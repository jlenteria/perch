import 'tv_platform.dart';

/// Brands that are known to use one of the supported TV platforms.
///
/// A brand is only a user-facing shortcut: the platform still decides which
/// transport the app speaks. Haier sets are usually Android TV / Google TV;
/// generic "SMART TV" boards usually run EShareServer. The scanner still
/// detects the real platform, e.g. an EShare Haier or a Haier Roku TV.
enum TvBrand {
  haier(
    label: 'Haier',
    defaultDeviceName: 'Haier TV',
    fallbackPlatform: TvPlatform.androidTv,
  ),
  smartTv(
    label: 'Smart TV',
    defaultDeviceName: 'SMART TV',
    fallbackPlatform: TvPlatform.eshare,
  );

  const TvBrand({
    required this.label,
    required this.defaultDeviceName,
    required this.fallbackPlatform,
  });

  final String label;

  /// Used when the user picks this brand but leaves the name empty.
  final String defaultDeviceName;

  /// The protocol to use when the TV cannot be auto-detected.
  final TvPlatform fallbackPlatform;

  /// Recognises a brand from the name a TV reports during discovery.
  ///
  /// "Smart TV" is only matched when it is the whole name, otherwise common
  /// names such as "Samsung Smart TV" would be mislabelled.
  static TvBrand? fromName(String? name) {
    if (name == null) return null;
    final lower = name.toLowerCase();
    if (lower.contains('haier')) return haier;

    final compact = lower.replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (compact == 'smarttv') return smartTv;
    return null;
  }
}
