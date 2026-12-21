import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/platform.dart';

/// The platform's own "working" spinner: the grey spokes on iOS, the
/// circular arc on Android.
///
/// The default size suits buttons, rows and navigation bars. Use
/// [AppSpinner.large] when the spinner is the only thing on the page.
class AppSpinner extends StatelessWidget {
  /// Radius of the iOS spinner.
  final double radius;

  /// Width and height of the Android spinner.
  final double materialSize;
  final Color? color;

  const AppSpinner({super.key, this.radius = 10, this.color})
      : materialSize = radius * 2;

  const AppSpinner.large({super.key, this.color})
      : radius = 14,
        materialSize = 36;

  @override
  Widget build(BuildContext context) {
    if (usesCupertinoControls(context)) {
      return CupertinoActivityIndicator(radius: radius, color: color);
    }

    return SizedBox.square(
      dimension: materialSize,
      child: CircularProgressIndicator(
        strokeWidth: (materialSize / 9).clamp(2.0, 4.0),
        color: color,
      ),
    );
  }
}
