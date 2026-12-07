import '../core/ui.dart';
import '../features/auth/auth_screens.dart';
import 'router.dart';

/// Away from the app longer than this, a PIN-protected ledger locks again.
const relockAfter = Duration(minutes: 1);

class SmartDokandarApp extends ConsumerStatefulWidget {
  const SmartDokandarApp({super.key});

  @override
  ConsumerState<SmartDokandarApp> createState() => _SmartDokandarAppState();
}

class _SmartDokandarAppState extends ConsumerState<SmartDokandarApp> {
  late final AppLifecycleListener _lifecycle;
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onHide: () => _leftAt = DateTime.now(),
      onShow: () {
        final left = _leftAt;
        _leftAt = null;
        if (left == null || !ref.read(bootProvider).hasValue) return;
        if (DateTime.now().difference(left) >= relockAfter) {
          ref.read(sessionProvider.notifier).lock();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boot = ref.watch(bootProvider);
    final theme = buildTheme();
    const locale = Locale('bn');
    const delegates = GlobalMaterialLocalizations.delegates;
    if (!boot.hasValue) {
      // Still reading the saved ledger, or reading it failed.
      return MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: theme,
        locale: locale,
        supportedLocales: const [locale],
        localizationsDelegates: delegates,
        home: SplashScreen(
          error: boot.hasError ? boot.error : null,
          onRetry: () => ref.invalidate(bootProvider),
        ),
      );
    }
    return MaterialApp.router(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: theme,
      locale: locale,
      supportedLocales: const [locale],
      localizationsDelegates: delegates,
      routerConfig: ref.watch(routerProvider),
    );
  }
}
