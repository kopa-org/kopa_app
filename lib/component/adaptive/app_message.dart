import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kopa/theme/app_colors.dart';
import 'package:kopa/theme/app_text_styles.dart';
import 'package:kopa/theme/spacing.dart';

enum AppMessageTone { neutral, success, error }

/// Shows short feedback such as "saved" or "could not save".
///
/// Android shows a snackbar at the bottom. iOS has no snackbar, so it shows
/// a banner that drops in from the top, above every page and sheet.
///
/// Take the messenger before an `await` and call [show] after it, the same
/// way as with `ScaffoldMessenger`:
///
/// ```dart
/// final messenger = AppMessenger.of(context);
/// await save();
/// messenger.show(l10n.saved);
/// ```
class AppMessenger {
  final bool _useBanner;
  final ScaffoldMessengerState? _scaffoldMessenger;
  final OverlayState? _overlay;
  final AppColors _colors;
  final AppTextStyles _styles;

  AppMessenger._(
    this._useBanner,
    this._scaffoldMessenger,
    this._overlay,
    this._colors,
    this._styles,
  );

  static AppMessenger of(BuildContext context) {
    final theme = Theme.of(context);
    final useBanner = theme.platform == TargetPlatform.iOS;

    return AppMessenger._(
      useBanner,
      ScaffoldMessenger.maybeOf(context),
      useBanner ? Overlay.maybeOf(context, rootOverlay: true) : null,
      theme.extension<AppColors>() ?? AppColors.light,
      theme.extension<AppTextStyles>() ?? AppTextStyles.light,
    );
  }

  static OverlayEntry? _currentBanner;

  void show(String message, {AppMessageTone tone = AppMessageTone.neutral}) {
    final background = switch (tone) {
      AppMessageTone.neutral => null,
      AppMessageTone.success => _colors.success,
      AppMessageTone.error => _colors.error,
    };

    final overlay = _overlay;
    if (!_useBanner || overlay == null || !overlay.mounted) {
      final messenger = _scaffoldMessenger;
      if (messenger == null || !messenger.mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text(message), backgroundColor: background),
      );
      return;
    }

    _removeBanner();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _TopBanner(
        message: message,
        background: background ?? _colors.dirt,
        foreground: _colors.white,
        textStyle: _styles.bodyBold,
        duration: tone == AppMessageTone.error
            ? const Duration(seconds: 5)
            : const Duration(seconds: 3),
        onDismissed: () {
          if (_currentBanner == entry) _removeBanner();
        },
      ),
    );
    _currentBanner = entry;
    overlay.insert(entry);
  }

  static void _removeBanner() {
    final banner = _currentBanner;
    _currentBanner = null;
    if (banner != null && banner.mounted) banner.remove();
  }
}

class _TopBanner extends StatefulWidget {
  final String message;
  final Color background;
  final Color foreground;
  final TextStyle textStyle;
  final Duration duration;
  final VoidCallback onDismissed;

  const _TopBanner({
    required this.message,
    required this.background,
    required this.foreground,
    required this.textStyle,
    required this.duration,
    required this.onDismissed,
  });

  @override
  State<_TopBanner> createState() => _TopBannerState();
}

class _TopBannerState extends State<_TopBanner>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
    reverseDuration: const Duration(milliseconds: 200),
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.duration, _dismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    _timer?.cancel();
    if (!mounted) return;
    await _controller.reverse();
    if (mounted) widget.onDismissed();
  }

  @override
  Widget build(BuildContext context) {
    final slide = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Spacing.md,
            vertical: Spacing.sm,
          ),
          child: FadeTransition(
            opacity: slide,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, -1),
                end: Offset.zero,
              ).animate(slide),
              child: Dismissible(
                key: const ValueKey('app-message-banner'),
                direction: DismissDirection.up,
                onDismissed: (_) => widget.onDismissed(),
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  child: GestureDetector(
                    onTap: _dismiss,
                    child: Material(
                      color: widget.background,
                      elevation: 6,
                      shadowColor: widget.background.withValues(alpha: .4),
                      borderRadius: BorderRadius.circular(Spacing.borderRadius),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: Spacing.md,
                          vertical: Spacing.itemGap,
                        ),
                        child: Text(
                          widget.message,
                          textAlign: TextAlign.center,
                          style: widget.textStyle
                              .copyWith(color: widget.foreground),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
