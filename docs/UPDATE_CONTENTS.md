# What is in this update

One bundle with everything since the dashboard: **72 files**. Extract it into the project root (the folder with `pubspec.yaml`), then follow the steps at the end.


## Add your key, real AI generation, model names and provider chips (8 files)

The Add your key screen (provider chips, Test key, Save key, Advanced model name), real posts written by Claude, ChatGPT or Gemini with the user's own key, the model fallback that remembers a working model, and the key store.

- `lib/models/llm_provider.dart`
- `lib/models/llm_types.dart`
- `lib/networking/llm_client.dart`
- `lib/screens/keys/api_key_screen.dart`
- `lib/services/key_store.dart`
- `lib/services/key_tester.dart`
- `lib/services/llm_post_generator.dart`
- `lib/services/post_generator.dart`

## Security layer: saves, broken-storage repair, redaction, safe log, screenshot guard (9 files)

Encrypted storage that verifies every save and repairs itself, legacy migration, secret redaction, safe logging, the screenshot guard (Dart side), the erase-everything service, the app services wiring, and the Privacy & data screen.

- `lib/screens/privacy/privacy_screen.dart`
- `lib/security/legacy_migration.dart`
- `lib/security/redaction.dart`
- `lib/security/safe_log.dart`
- `lib/security/screen_guard.dart`
- `lib/security/secure_screen.dart`
- `lib/security/secure_storage.dart`
- `lib/services/app_services.dart`
- `lib/services/data_eraser.dart`

## Scheduling (6 files)

Per-platform day and time scheduling saved on the device: the controller, storage, add/edit sheets, date and time pickers, and the tappable post tile.

- `lib/models/dashboard_models.dart`
- `lib/screens/schedule/schedule_sheets.dart`
- `lib/services/schedule_controller.dart`
- `lib/services/schedule_repository.dart`
- `lib/widgets/schedule_pickers.dart`
- `lib/widgets/scheduled_post_tile.dart`

## Connected accounts and walkthroughs (7 files)

Per-platform key forms (Instagram, TikTok, YouTube, Facebook, Threads), sign-in entry for X, the step-by-step walkthrough screen, and the encrypted credential store.

- `lib/models/platform_connection.dart`
- `lib/models/walkthrough.dart`
- `lib/screens/accounts/connected_accounts_screen.dart`
- `lib/screens/accounts/platform_credentials_screen.dart`
- `lib/screens/walkthrough/walkthrough_screen.dart`
- `lib/services/platform_credentials.dart`
- `lib/widgets/step_dots.dart`

## Onboarding update and local saves (4 files)

The restyled onboarding walkthrough (stage name, writing style, platforms, AI choice) and its encrypted local save.

- `lib/models/onboarding_data.dart`
- `lib/repositories/local_onboarding_repository.dart`
- `lib/repositories/onboarding_repository.dart`
- `lib/screens/onboarding/onboarding_screen.dart`

## Dashboard and the Create, Calendar, Analytics and More tabs (8 files)

The app root, the tab shell, the dashboard (greeting, checklist, momentum, tribe growth, today's queue), Create, Calendar, Analytics and More.

- `lib/data/mock_data.dart`
- `lib/main.dart`
- `lib/screens/analytics/analytics_tab.dart`
- `lib/screens/calendar/calendar_tab.dart`
- `lib/screens/create/create_tab.dart`
- `lib/screens/dashboard/dashboard_shell.dart`
- `lib/screens/dashboard/dashboard_tab.dart`
- `lib/screens/more/more_tab.dart`

## Design system and shared helpers (16 files)

The theme, colors and reusable widgets (buttons, cards, chips, charts, inputs), plus date and platform helpers.

- `lib/theme/app_colors.dart`
- `lib/theme/app_theme.dart`
- `lib/theme/platform_colors.dart`
- `lib/utils/date_format.dart`
- `lib/utils/platforms.dart`
- `lib/widgets/action_buttons.dart`
- `lib/widgets/app_card.dart`
- `lib/widgets/app_input.dart`
- `lib/widgets/app_switch.dart`
- `lib/widgets/gradient_header.dart`
- `lib/widgets/momentum_ring.dart`
- `lib/widgets/pill_chip.dart`
- `lib/widgets/platform_dot.dart`
- `lib/widgets/screen_title.dart`
- `lib/widgets/section_label.dart`
- `lib/widgets/sparkline.dart`

## Tests (8 files)

Redaction, storage repair, how keys travel over the network, persistence and migration, platform credentials, guides, the setup helper, and the privacy rules.

- `test/apply_setup_test.dart`
- `test/llm_client_test.dart`
- `test/persistence_test.dart`
- `test/platform_credentials_test.dart`
- `test/privacy_rules_test.dart`
- `test/redaction_test.dart`
- `test/secure_storage_test.dart`
- `test/walkthrough_test.dart`

## Tooling (2 files)

tool/check_privacy.dart enforces the privacy and layering rules. tool/apply_setup.dart makes the manifest and .gitignore edits for you.

- `tool/apply_setup.dart`
- `tool/check_privacy.dart`

## Documentation (2 files)

The privacy and security rules, data inventory, architecture map and this list.

- `docs/PRIVACY_AND_SECURITY.md`
- `docs/UPDATE_CONTENTS.md`

## Android (2 files)

Backup-exclusion rules and MainActivity.kt with the native half of the screenshot guard.

- `android/app/src/main/kotlin/com/example/androidtribe/MainActivity.kt`
- `android/app/src/main/res/xml/data_extraction_rules.xml`


## Not included

- **The iOS app and the Azure Functions backend (`TribeBuilder-API`).** Those are part of your existing iOS repo, not something built here. This Android app does not contact that backend; everything it saves stays on the device. If you want Android to use the backend later (for example for sign-in), the privacy rules in `PRIVACY_AND_SECURITY.md` say how to do it safely.
- **Direct posting and sign-in** are not built yet. Keys are saved encrypted, and X shows a "sign-in not available yet" entry.

## Install, in short

1. Extract into the project root, replacing files.
2. `dart run tool/apply_setup.dart` (shows what it would change), then `dart run tool/apply_setup.dart --apply`.
3. `flutter pub add http flutter_secure_storage share_plus` then `flutter pub get`.
4. `dart run tool/check_privacy.dart` and `flutter test`.
5. Stop the app fully, then `flutter run` (a full restart, not hot reload).

