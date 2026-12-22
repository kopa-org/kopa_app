import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// The link that opens the phone's own messaging app with [body] ready to
/// send to [phone]. The user sends the message themselves; nothing is sent
/// by Kopa.
///
/// iOS and Android disagree on how the text is attached: iOS wants
/// `sms:<number>&body=`, Android `sms:<number>?body=`.
Uri smsComposerUri({
  required String phone,
  required String body,
  TargetPlatform? platform,
}) {
  final number = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  final separator =
      (platform ?? defaultTargetPlatform) == TargetPlatform.iOS ? '&' : '?';
  // encodeComponent keeps spaces as %20; a query-style "+" would show up as
  // a plus sign in the message.
  return Uri.parse('sms:$number${separator}body=${Uri.encodeComponent(body)}');
}

/// Opens the messaging app; false when the device cannot (e.g. a tablet
/// without messaging).
Future<bool> openSmsComposer({
  required String phone,
  required String body,
}) async {
  try {
    return await launchUrl(smsComposerUri(phone: phone, body: body));
  } catch (_) {
    return false;
  }
}
