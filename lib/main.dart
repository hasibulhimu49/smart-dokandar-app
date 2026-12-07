import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'data/error_log.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  installErrorLog();
  // A one-handed counter app: layouts are designed for portrait only.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const ProviderScope(child: SmartDokandarApp()));
}
