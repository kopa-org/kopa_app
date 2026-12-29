import 'package:flutter/material.dart';
import 'package:kopa/component/adaptive/kopa_loader.dart';

/// Fills the space of a page or section while it loads.
class LoadingIndicator extends StatelessWidget {
  const LoadingIndicator({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: KopaLoader(),
        ),
      );
}
