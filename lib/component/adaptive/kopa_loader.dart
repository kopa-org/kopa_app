import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:kopa/l10n/app_localizations.dart';
import 'package:kopa/theme/app_colors.dart';

/// Kopa's walking hand: shown while a whole page or card loads, and in the big
/// buttons of the start flow. Rows and small buttons keep the platform's
/// spinner (`AppSpinner`).
class KopaLoader extends StatefulWidget {
  final double height;

  /// The colour inside the hand; match what is behind it.
  final Color? fill;

  /// The colour of the hand's outline; ink when null.
  final Color? line;

  const KopaLoader({super.key, this.height = 152, this.fill, this.line});

  @override
  State<KopaLoader> createState() => _KopaLoaderState();
}

class _KopaLoaderState extends State<KopaLoader>
    with SingleTickerProviderStateMixin {
  static const _frames = 16;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 640),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fill = widget.fill ?? AppColors.of(context).background;
    // Every frame stays in the tree, so none flickers in as it loads.
    final frames = [
      for (var i = 0; i < _frames; i++)
        SvgPicture.asset(
          'assets/illustrations/walk/${i.toString().padLeft(2, '0')}.svg',
          height: widget.height,
          width: widget.height * 210 / 228,
          colorMapper: _HandMapper(fill, widget.line),
          excludeFromSemantics: true,
        ),
    ];

    return Semantics(
      label: AppLocalizations.of(context)?.uiLoading,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => IndexedStack(
          index: (_controller.value * _frames).floor() % _frames,
          children: frames,
        ),
      ),
    );
  }
}

/// The frames are drawn with a white fill and an ink line, which become the
/// wanted colours.
@immutable
class _HandMapper extends ColorMapper {
  final Color fill;
  final Color? line;

  const _HandMapper(this.fill, this.line);

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) =>
      switch (attributeName) {
        'fill' => fill,
        'stroke' => line ?? color,
        _ => color,
      };

  @override
  bool operator ==(Object other) =>
      other is _HandMapper && other.fill == fill && other.line == line;

  @override
  int get hashCode => Object.hash(fill, line);
}
