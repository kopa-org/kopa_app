import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// A phone the screen contracts are laid out on: its logical size, pixel
/// ratio, safe area insets and platform. Layout baselines are kept per device.
class DeviceProfile {
  const DeviceProfile({
    required this.name,
    required this.size,
    required this.pixelRatio,
    required this.padding,
    required this.platform,
  });

  final String name;
  final Size size;
  final double pixelRatio;
  final EdgeInsets padding;
  final TargetPlatform platform;

  /// Smallest supported iPhone: catches buttons pushed off screen.
  static const iPhoneSE = DeviceProfile(
    name: 'iphone_se',
    size: Size(375, 667),
    pixelRatio: 2,
    padding: EdgeInsets.only(top: 20),
    platform: TargetPlatform.iOS,
  );

  /// A current notched iPhone with a home indicator.
  static const iPhone15 = DeviceProfile(
    name: 'iphone_15',
    size: Size(393, 852),
    pixelRatio: 3,
    padding: EdgeInsets.only(top: 59, bottom: 34),
    platform: TargetPlatform.iOS,
  );

  /// A typical Android phone with gesture navigation.
  static const pixel7 = DeviceProfile(
    name: 'pixel_7',
    size: Size(412, 915),
    pixelRatio: 2.625,
    padding: EdgeInsets.only(top: 24, bottom: 24),
    platform: TargetPlatform.android,
  );

  static const all = [iPhoneSE, iPhone15, pixel7];

  void applyTo(WidgetTester tester) {
    final view = tester.view;
    view.physicalSize = size * pixelRatio;
    view.devicePixelRatio = pixelRatio;
    final physicalPadding = FakeViewPadding(
      left: padding.left * pixelRatio,
      top: padding.top * pixelRatio,
      right: padding.right * pixelRatio,
      bottom: padding.bottom * pixelRatio,
    );
    view.padding = physicalPadding;
    view.viewPadding = physicalPadding;
    addTearDown(view.reset);
  }

  @override
  String toString() => name;
}

/// Runs a test once per device, with [debugDefaultTargetPlatformOverride]
/// set to the device's platform for the duration of the test.
class DeviceVariant extends TestVariant<DeviceProfile> {
  DeviceVariant([Iterable<DeviceProfile> devices = DeviceProfile.all])
      : values = devices.toSet();

  @override
  final Set<DeviceProfile> values;

  /// The device of the test that is running.
  DeviceProfile get current => _current!;
  DeviceProfile? _current;

  @override
  String describeValue(DeviceProfile value) => value.name;

  @override
  Future<TargetPlatform?> setUp(DeviceProfile value) async {
    _current = value;
    final previous = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = value.platform;
    return previous;
  }

  @override
  Future<void> tearDown(DeviceProfile value, covariant Object? memento) async {
    debugDefaultTargetPlatformOverride = memento as TargetPlatform?;
    _current = null;
  }
}
