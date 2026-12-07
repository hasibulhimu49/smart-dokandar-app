# Release Checklist — স্মার্ট দোকানদার

Version 1.0.0+1 · checked 2 December 2026

## Done

- [x] `flutter clean`, `flutter pub get`
- [x] `flutter analyze` — no issues
- [x] `flutter test` — 96 of 96 passed
- [x] `flutter build apk --release --split-per-abi` — three APKs, 20.3–23.4 MB each
- [x] `flutter build appbundle --release` — succeeded (60.3 MB; Play serves each phone its own part)
- [x] Release APK installed and run on Android emulator
- [x] App name set: স্মার্ট দোকানদার (Android and iOS)
- [x] Launcher icon from the logo (Android legacy + adaptive, iOS set)
- [x] Start-up screen shows the logo
- [x] Release APK requests no permissions
- [x] Manifest declares the SMS, dialler and web links the app opens
- [x] No secrets, API keys, debug prints or TODOs in `lib/`
- [x] Signing files are git-ignored
- [x] Build reads a release keystore from `android/key.properties` when present
- [x] PINs stored hashed; staff PINs and permissions enforced
- [x] Ledger stored in SQLite; old data migrated on first launch
- [x] Backup file save and restore; Android device backup enabled
- [x] Receipt print and PDF
- [x] Main colour meets 4.5:1 contrast
- [x] Every screen passes at 2× text size
- [x] Wrong PINs are slowed down: a growing wait after five
- [x] Quick entry: a sale or credit by amount alone
- [x] Staff see only the totals and buttons their permissions cover
- [x] Backup reminder on Home; problem log on the Help page
- [x] Privacy notice and terms pages in the app (**draft wording**)

## Must do before a public release

- [ ] **Create a release keystore and `android/key.properties`.**

  ```
  keytool -genkey -v -keystore ~/smartdokandar-release.jks \
    -keyalg RSA -keysize 2048 -validity 10000 -alias smartdokandar
  ```

  `android/key.properties`:

  ```
  storeFile=/absolute/path/to/smartdokandar-release.jks
  storePassword=...
  keyAlias=smartdokandar
  keyPassword=...
  ```

  Keep the keystore and passwords backed up somewhere safe. Losing them means
  you can never update the app on Google Play.

- [ ] **Replace the demo login when the backend is ready.** The OTP code is
  always `1234` (`DemoAuthRepository` in `lib/data/repositories.dart`). Write
  a real `AuthRepository` and switch `authRepositoryProvider` in
  `lib/data/providers.dart` to it. Until then anyone who knows the demo code
  can get past "Forgot PIN".
- [ ] Confirm the application ID `com.smartdokandar.smartdokandar_app`. It
  cannot be changed after the first upload.
- [ ] **Finish the privacy notice and terms.** The pages in the app
  (`lib/features/settings/legal_screens.dart`) are a draft and say so. Add
  the business name and contact, have a lawyer review them, remove the draft
  notice, and publish the privacy notice at a public web address for the
  store listing.
- [ ] **Give the app a support number** by adding
  `--dart-define=SUPPORT_PHONE=01XXXXXXXXX` to the build command. Without it
  the app shows no support contact.
- [ ] Build the app bundle for Google Play with the release key:
  `flutter build appbundle --release`.
- [ ] Try the release build on at least one real, low-cost Android phone.
- [ ] Check the launcher icon on a real launcher (round and square masks).

## Should do

- [ ] Tell pilot users to save a backup file regularly and keep it off the phone.
- [ ] Try a real printer (only the print preview was reached).
- [ ] Check Android device backup: install on a second phone with the same Google account.
- [ ] Store listing: screenshots, short and full description in Bangla.
- [ ] Listen through the main flows with TalkBack.
- [ ] Bump `version:` in `pubspec.yaml` for every upload.

## iOS (not started)

- [ ] Install full Xcode and CocoaPods.
- [ ] `flutter build ios --release`, set bundle ID, team and signing.
- [ ] Test the reminder hand-off, printing and the backup file picker (link schemes are already declared in `ios/Runner/Info.plist`).
- [ ] Test on a device.

## Re-run before every release

```
flutter clean
flutter pub get
flutter analyze
flutter test
# to hand over in person (arm64-v8a fits almost all current phones):
flutter build apk --release --split-per-abi --dart-define=SUPPORT_PHONE=01XXXXXXXXX
# for Google Play:
flutter build appbundle --release --dart-define=SUPPORT_PHONE=01XXXXXXXXX
```

Keep `appVersion` in `lib/core/support.dart` the same as `version:` in
`pubspec.yaml`; a test fails if they differ.
