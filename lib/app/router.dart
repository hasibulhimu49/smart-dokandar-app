import '../core/ui.dart';
import '../data/repositories.dart';
import '../features/auth/auth_screens.dart';
import '../features/home/alerts.dart';
import '../features/home/home_screen.dart';
import '../features/inventory/product_detail_screen.dart';
import '../features/inventory/product_form_screen.dart';
import '../features/inventory/stock_screen.dart';
import '../features/money/expense.dart';
import '../features/money/money_screen.dart';
import '../features/money/transactions_screen.dart';
import '../features/money/txn_detail_screen.dart';
import '../features/parties/party_kind.dart';
import '../features/parties/party_ledger_screen.dart';
import '../features/parties/party_list_screen.dart';
import '../features/parties/payment_screen.dart';
import '../features/parties/reminder.dart';
import '../features/reports/report.dart';
import '../features/sales/purchase_screen.dart';
import '../features/sales/sale_screen.dart';
import '../features/settings/legal_screens.dart';
import '../features/settings/more_screen.dart';
import '../features/settings/settings_screens.dart';
import '../features/staff/staff_screen.dart';
import 'shell.dart';

const _gateRoutes = {'/login', '/otp', '/setup', '/lock'};

/// Readable by anyone, before signing in too.
const _openRoutes = {'/privacy', '/terms'};

/// Shown when a staff member opens a page their permissions do not cover.
class _DeniedScreen extends StatelessWidget {
  const _DeniedScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.lock_person_outlined,
            title: 'এই কাজের অনুমতি নেই',
            message: 'এই পাতাটি খুলতে মালিকের অনুমতি লাগবে।',
            actionLabel: 'ফিরে যান',
            actionIcon: Icons.arrow_back,
            onAction: () =>
                context.canPop() ? context.pop() : context.go('/home'),
          ),
        ),
      ),
    );
  }
}

/// Where the user must be, given sign-in, shop setup and PIN state.
/// Returns null when [location] is allowed.
String? gateRedirect({
  required String location,
  required bool signedIn,
  required bool hasShop,
  required bool locked,
}) {
  if (_openRoutes.contains(location)) return null;
  if (!signedIn) {
    return location == '/login' || location == '/otp' ? null : '/login';
  }
  if (!hasShop) return location == '/setup' ? null : '/setup';
  if (locked) return location == '/lock' ? null : '/lock';
  return _gateRoutes.contains(location) ? '/home' : null;
}

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.listen(
    ledgerProvider.select((d) => (d.shop == null, d.settings.pin == null)),
    (_, _) => refresh.value++,
  );
  ref.onDispose(refresh.dispose);

  GoRoute page(String path, Widget Function(GoRouterState s) build) =>
      GoRoute(path: path, builder: (_, s) => build(s));

  String id(GoRouterState s) => s.pathParameters['id']!;

  return GoRouter(
    initialLocation: '/home',
    errorBuilder: (context, _) => Scaffold(
      appBar: AppBar(),
      body: Center(
        child: EmptyState(
          icon: Icons.explore_off_outlined,
          title: 'পাতাটি পাওয়া যায়নি',
          actionLabel: 'হোমে ফিরে যান',
          actionIcon: Icons.home_outlined,
          onAction: () => context.go('/home'),
        ),
      ),
    ),
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final ledger = ref.read(ledgerProvider);
      if (state.matchedLocation == '/otp' && state.extra is! OtpChallenge) {
        return '/login';
      }
      final gate = gateRedirect(
        location: state.matchedLocation,
        signedIn: session.signedIn,
        hasShop: ledger.shop != null,
        locked: ledger.settings.pin != null && !session.unlocked,
      );
      if (gate != null) return gate;
      return ref.read(accessProvider).mayOpen(state.matchedLocation)
          ? null
          : '/denied';
    },
    routes: [
      page('/login', (_) => const LoginScreen()),
      page('/otp', (s) => OtpScreen(challenge: s.extra! as OtpChallenge)),
      page('/setup', (_) => const ShopFormScreen(setup: true)),
      page('/lock', (_) => const LockScreen()),
      page('/denied', (_) => const _DeniedScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, _) => HomeScreen(
                  onTab: (i) => StatefulNavigationShell.of(context).goBranch(i),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [page('/stock', (_) => const StockScreen())],
          ),
          StatefulShellBranch(
            routes: [
              page(
                '/customers',
                (_) => const PartyListScreen(kind: PartyKind.customer),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              page(
                '/suppliers',
                (_) => const PartyListScreen(kind: PartyKind.supplier),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [page('/more', (_) => const MoreScreen())],
          ),
        ],
      ),
      // Full-screen pages opened on top of the tabs.
      page(
        '/sale',
        (s) => SaleScreen(customerId: s.uri.queryParameters['customer']),
      ),
      page(
        '/purchase',
        (s) => PurchaseScreen(supplierId: s.uri.queryParameters['supplier']),
      ),
      page('/stock/new', (_) => const ProductFormScreen()),
      page('/stock/:id', (s) => ProductDetailScreen(id: id(s))),
      page('/stock/:id/edit', (s) => ProductFormScreen(id: id(s))),
      page(
        '/customers/:id',
        (s) => PartyLedgerScreen(kind: PartyKind.customer, id: id(s)),
      ),
      page(
        '/customers/:id/payment',
        (s) => PaymentScreen(kind: PartyKind.customer, id: id(s)),
      ),
      page(
        '/suppliers/:id',
        (s) => PartyLedgerScreen(kind: PartyKind.supplier, id: id(s)),
      ),
      page(
        '/suppliers/:id/payment',
        (s) => PaymentScreen(kind: PartyKind.supplier, id: id(s)),
      ),
      page('/money', (_) => const MoneyScreen()),
      page('/expenses', (_) => const ExpensesScreen()),
      page('/transactions', (_) => const TransactionsScreen()),
      page(
        '/transactions/:id',
        (s) => TxnDetailScreen(
          id: id(s),
          justDone: s.uri.queryParameters['done'] == '1',
        ),
      ),
      page('/report', (_) => const ReportScreen()),
      page('/reminders', (_) => const RemindersScreen()),
      page('/alerts', (_) => const AlertsScreen()),
      page('/staff', (_) => const StaffScreen()),
      page('/settings/shop', (_) => const ShopFormScreen()),
      page('/settings/receipt', (_) => const ReceiptSettingsScreen()),
      page('/settings/security', (_) => const SecurityScreen()),
      page('/settings/backup', (_) => const BackupScreen()),
      page('/help', (_) => const HelpScreen()),
      page('/privacy', (_) => const LegalScreen(LegalDoc.privacy)),
      page('/terms', (_) => const LegalScreen(LegalDoc.terms)),
    ],
  );
});
