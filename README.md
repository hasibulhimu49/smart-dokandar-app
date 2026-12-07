# স্মার্ট দোকানদার (Smart Dokandar)

Bangla ledger app for small shops: sales, customer dues, stock, suppliers,
cash, expenses and a profit report. Data is stored on the device.

## Run

```bash
flutter pub get
flutter run
flutter analyze && flutter test
```

Release builds: see [RELEASE_CHECKLIST.md](RELEASE_CHECKLIST.md). The support
phone number is given at build time with
`--dart-define=SUPPORT_PHONE=01XXXXXXXXX`; without it the app shows none.

Sign-in is in demo mode (no SMS server yet); the OTP screen shows the code.

## Layout

- `lib/app/` – theme, router, bottom-navigation shell
- `lib/core/` – formatting, labels, shared widgets
- `lib/data/` – models, business rules (`ledger_ops.dart`), repositories, providers
- `lib/features/` – one folder per module (auth, home, sales, parties, inventory, money, reports, staff, settings)

To connect a backend, implement `LedgerRepository` and `AuthRepository`
(`lib/data/repositories.dart`) and override the two providers in
`lib/data/providers.dart`.

The original design exports are in `smartdekandar-screen/`.
