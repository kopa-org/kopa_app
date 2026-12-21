import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Whether system-level controls (alerts, spinners, pickers, menus) should
/// use the iOS look. Brand design stays the same on both platforms; only
/// these controls follow the platform.
bool usesCupertinoControls(BuildContext context) {
  final platform = Theme.of(context).platform;
  return platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
}

/// The back arrow for a custom header: a chevron on iOS, an arrow on Android.
IconData appBackIcon(BuildContext context) =>
    usesCupertinoControls(context) ? CupertinoIcons.back : Icons.arrow_back;

/// The on-screen rectangle of the widget that owns [context].
///
/// iPad shows the share sheet as a popover and needs to know what it points
/// at; pass this as `ShareParams.sharePositionOrigin`. Read it before any
/// `await`, while the context is still mounted.
Rect? shareOriginOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}
