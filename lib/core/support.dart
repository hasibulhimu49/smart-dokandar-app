/// Who the shopkeeper can reach for help, and which build this is.
library;

import 'format.dart';

/// Shown in problem reports. Kept in step with `version:` in pubspec.yaml by
/// a test.
const appVersion = '1.0.0';

/// The support line, given when the app is built:
/// `flutter build apk --dart-define=SUPPORT_PHONE=01XXXXXXXXX`.
/// Until a number is given, the app shows no support contact at all.
const _supportPhoneRaw = String.fromEnvironment('SUPPORT_PHONE');

/// The support number as 11 local digits, or null when none was configured.
String? get supportPhone => normalizePhone(_supportPhoneRaw);
