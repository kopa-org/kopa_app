// The statistics tab is the same for every role; this pins its layout.
// See test/ui_contract/README.md.
import 'package:kopa/navigation/app_router.dart';

import 'support/app_harness.dart';
import 'support/screen_contract.dart';

void main() {
  setUpScreenContracts();

  testScreenContract(const ScreenContract(
    name: 'statistics',
    location: AppRouter.statistics,
    controls: [],
  ));
}
