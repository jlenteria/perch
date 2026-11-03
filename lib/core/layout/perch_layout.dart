import 'package:flutter/widgets.dart';

/// The sizes at which the layout starts to give way.
///
/// "Compact" is narrower than any phone (the narrowest is 320 logical
/// pixels) but a desktop window can be dragged much tighter, so controls that
/// rely on a fixed width have to fold before they run out of room.
abstract final class PerchLayout {
  /// Below this, labelled controls stack their icon above the word and pages
  /// drop their least important side detail.
  static const compact = 380.0;

  /// The widest a form or list gets before it is centred on a large window.
  static const readable = 560.0;

  static double widthOf(BuildContext context) =>
      MediaQuery.sizeOf(context).width;

  static bool isCompact(BuildContext context) => widthOf(context) < compact;

  /// Side inset for dialogs: generous on a desktop, tight on a phone so the
  /// form keeps its width. [AlertDialog]'s default 40 px each side leaves too
  /// little room once the window is narrow or the text is large.
  static EdgeInsets dialogInsets(BuildContext context) {
    final width = widthOf(context);
    final side = width < 420
        ? 12.0
        : width < 720
        ? 24.0
        : 40.0;
    return EdgeInsets.symmetric(horizontal: side, vertical: 24);
  }

  /// Inner padding for a dialog, paired with [dialogInsets].
  static double dialogPadding(BuildContext context) =>
      widthOf(context) < 420 ? 16 : 24;
}
