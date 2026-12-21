import 'package:flutter/widgets.dart';

/// Decides what the Android back gesture does on a main tab's root page.
///
/// On the Home tab the system closes the app, as Android users expect, and
/// the predictive-back preview of the launcher keeps working. On any other
/// tab, back first returns to Home, so one stray gesture never closes the
/// app from deep inside it.
///
/// go_router asks the tab's own navigator first, so pages pushed on top of
/// a tab still pop normally. iOS has no back gesture on a root page, so this
/// does nothing there.
class MainTabBackScope extends StatelessWidget {
  final bool isHomeTab;
  final VoidCallback onReturnHome;
  final Widget child;

  const MainTabBackScope({
    super.key,
    required this.isHomeTab,
    required this.onReturnHome,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: isHomeTab,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onReturnHome();
      },
      child: child,
    );
  }
}
