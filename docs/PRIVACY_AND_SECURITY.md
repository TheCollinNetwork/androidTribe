# TribeBuilder (Android): privacy and security rules

This is the baseline for how the Android app handles private information.
It is enforced by code, not by memory: `dart run tool/check_privacy.dart`
and `flutter test` fail when a rule is broken.

## Principles

1. **Private data stays on the device.** The only thing that leaves is an AI
   request the user starts, sent to the provider they chose, with their own key.
2. **Secrets get the strictest handling.** API keys (and any future login
   tokens) are encrypted, never shown in full, never logged, never copied, never
   placed in a URL, and never backed up.
3. **One door in, one door out.** Everything private goes through
   `SecretStorage`. Everything networked goes through `lib/networking/`.
4. **Make the safe way the easy way.** New code should have nothing to decide:
   use the helper, and the rule is met.

## What is stored, and where

| Data | Examples | Class | Stored | Leaves the device? |
|---|---|---|---|---|
| API keys | Claude / ChatGPT / Gemini key | **Secret** | Encrypted (Android Keystore) | Only to that provider, when generating |
| AI provider + model choice | "ChatGPT", model name | Private | Encrypted | No |
| Persona | Stage name, writing samples, platforms | Private | Encrypted | Name and samples go to the provider when generating |
| Scheduled posts | Caption, platform, time | Private | Encrypted | No (only if the user taps Copy or Share) |
| Drafts in progress | Idea, generated text | Private | Memory only | Idea goes to the provider when generating |
| Platform account keys | Instagram, Facebook and Threads tokens; TikTok and YouTube client secrets and tokens | **Secret** | Encrypted, one record per platform (`SecurePlatformCredentialStore`) | Not yet: direct posting is off, so nothing is sent to these platforms. When it is turned on, each key goes only to its own platform |
| Sign-in sessions (not built yet) | Access and refresh tokens from signing in to X | **Secret** | Must use `SecretStorage`, same rules as keys | Only to that platform |
| Platform account IDs | Instagram account ID, Page ID, client key | Private | Same record, shown in full | Same as above |

Where each is shown: keys appear only as the last four characters, on a screen
that blocks screenshots and the Recents preview. Nothing private appears in
logs, error messages, notifications, URLs or the clipboard.

## Rules (the IDs match the checker's output)

**Storage and network**
- **P1** The storage plugins are used in exactly one file each:
  `flutter_secure_storage` in `lib/security/secure_storage.dart`,
  `shared_preferences` in `lib/security/legacy_migration.dart` (migration only).
  Everything else uses `SecretStorage`.
- **P2** Only `lib/networking/` imports the HTTP package, and it only uses HTTPS.

**Layers** (the Flutter version of the iOS package layout; see below)
- **L1** `screens/` and `widgets/` never import networking, storage plugins or
  raw storage. They go through a service from `AppServices`.
- **L2** `services/`, `networking/`, `security/`, `repositories/` and `models/`
  never import UI code.

**Secrets**
- **S1** No `print`, `debugPrint` or `dart:developer`. Use `SafeLog`: it masks
  secrets and is silent in release builds.
- **S2** No key-shaped strings in source, even in comments.
- **S3** No `http://` addresses.
- **S4** A secret is never put into text outside `lib/networking/`. Keys go in
  request headers, never in URLs or bodies.
- **S5** Screens never show a raw error (`$e`). Use `${safeMessage(e)}`, which
  masks secrets, removes noise and caps length. The network layer also scrubs
  provider error text, because some providers echo part of a bad key.
- **S6** A screen with a masked field must be wrapped in `SecureScreen`.
- **S7** A secret is never copied to the clipboard.

**Repository**
- **G1** `.gitignore` covers `.env`, `*.jks`, `*.keystore`, `*.p12`, `*.pem`,
  `key.properties`, `local.properties`, `secrets.json`.
- **G2** None of those files is tracked by git.

**Android settings**
- **A1** In `AndroidManifest.xml`'s `<application>`: `android:allowBackup="false"`,
  `android:usesCleartextTraffic="false"`,
  `android:dataExtractionRules="@xml/data_extraction_rules"`, plus the
  `INTERNET` permission, and `res/xml/data_extraction_rules.xml` present.
- **A2** `MainActivity.kt` contains the `tribebuilder/secure_screen` channel
  that powers `SecureScreen`.

## Architecture map (iOS package layout to Flutter)

| iOS `TribeBuilderCore` | Android `lib/` |
|---|---|
| `App/` (RootView, MainTabView, CreateContentView) | `main.dart`, `screens/` |
| `Models/` | `models/` |
| `Services/` | `services/`, `repositories/` |
| `Networking/` | `networking/` |
| `Protocols/` | abstract classes: `KeyStore`, `PostGenerator`, `ScheduleRepository`, `OnboardingRepository`, `SecretStorage` |
| `DesignSystem/` (TBButton, TBCard, brand colors) | `theme/`, `widgets/` (GradientButton, AppCard, AppColors) |
| `Extensions/` | `utils/` |
| `ViewModels/` | controllers such as `ScheduleController` |
| `DevMode/` | debug-only tiles guarded by `kDebugMode` |
| Keychain wrapper | `security/` (`SecureStorage`, redaction, `SafeLog`, `SecureScreen`) |

Dependencies point one way:

```
screens, widgets  ->  services, repositories  ->  networking, security, models
```

`services/app_services.dart` is the single place objects are created and wired.
The iOS backend (`TribeBuilder-API`) is not used by this Android build. If it is
added later, see "Changing the rules" below.

## Adding things safely

**A new kind of private data:** store it through `SecretStorage` (never
`shared_preferences`), add it to the table above and to the Privacy & data
screen, and make sure "Erase all data" clears it (it clears everything in
`SecretStorage`, so using it is enough).

**A new AI provider:** add it to `LlmProvider` and to `LlmClient`. Keep the key in
a header, add a test next to the existing ones in `test/llm_client_test.dart`
that proves the key is not in the URL or body, and extend `redaction.dart` if
the provider's keys have a recognisable shape.

**How a platform connects:** each `PlatformSpec` has a `method`. Today X signs in; every other platform uses keys. `keys` means
the user pastes credentials they create themselves, guided by that platform's
step-by-step walkthrough. `signIn` means the user logs in to the platform and
nothing is pasted. To change how a platform connects, change its `method` in
`lib/models/platform_connection.dart`; the screens follow automatically. Key
platforms show the key form and guide; sign-in platforms never ask for keys, and
a saved record for a sign-in platform is never counted as connected.

**When sign-in is built:** the tokens it returns are secrets and follow every
rule above (stored only via `SecretStorage`, masked, redacted, erased with
everything else). Use the platform's secure browser sign-in with PKCE, request
the minimum permissions, and keep any client secret on the server (the existing
TribeBuilder backend), never inside the app. Do the token exchange and refresh
there or with a public-client flow, and write refreshed tokens back through the
store.

**A new platform connection:** add a `PlatformSpec` in
`lib/models/platform_connection.dart` listing exactly the fields that platform
needs, plus its walkthrough steps (the last step is always "Paste ... here"; a test enforces it). Mark every key, secret and token `secret: true` (a test fails if a field
whose name contains "secret", "token" or "api_key" is not). Plain identifiers
such as an account ID are the only fields that may be `secret: false`. Storage,
masking, redaction and erasing then come for free.

**When direct posting is built:** credentials are read from
`PlatformCredentialStore` inside `lib/networking/` only. Several platforms
expire or rotate credentials (Meta tokens about every 60 days, TikTok access
tokens every 24 hours and refresh tokens on every use, YouTube access tokens
hourly), so the posting code must write refreshed values back through the store,
not keep them in memory. Never send a token in a URL: use a header or the
request body. Never ship an app-wide client secret inside the app.

**Analytics or crash reporting:** not present today. Before adding any, scrub
captions, writing samples and keys from what it collects, update the Privacy &
data screen, and re-read this document.

## Changing the rules

If the app starts talking to the TribeBuilder backend, the Privacy & data screen
(which currently says nothing is sent to TribeBuilder servers) becomes untrue.
Update it, this document and the checker in the same change.

## Checking

- `dart run tool/check_privacy.dart` runs every rule above on the project.
- `dart run tool/check_privacy.dart --self-test` proves the checker itself still
  catches each kind of mistake.
- `flutter test` runs those plus tests for redaction, storage repair, how the
  key travels over the network, migration, and erasing.

## Honest limits

- A rooted phone, or malware with accessibility control, can read what the app
  can read. Keys are only as safe as the device and its lock screen.
- Blocking screenshots does not stop someone photographing the screen.
- The AI provider receives the idea and the writing samples when a post is
  generated; that is how generation works.
- Pasting a key puts it on the system clipboard, where Android keeps it until
  something else is copied. Copy any harmless text afterwards to replace it.
- Pasted keys are only as good as what the platform issues. Some platforms
  will not publicly publish from an unapproved app (TikTok and YouTube force posts
  to private until the app is audited), regardless of how the keys are stored.
- The checker is pattern-based. It catches common mistakes, not every possible one.
- Obfuscated release builds (`flutter build apk --obfuscate --split-debug-info=...`)
  make the app harder to read, but they are not a security boundary. That is why
  there are no secrets in the app itself.
