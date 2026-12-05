# AcidEase app — start here

Context for any agent (or teammate) picking up the AcidEase mobile app. Read this first, then `ARCHITECTURE.md`,
`SCREENS.md`, and the newest entries in `PROGRESS.md`.

## What it is

AcidEase is a student team's acid reflux companion app (Chapters 1–5 of the proposal). The mascot is **Lito**, a
water-drop character. This folder's app is a **working prototype** of the eight mockup screens in **Chapter 2,
Figures 7–10**. Every screen works: data is saved, patterns are computed from the log, the PDF report is real, and the
dinner reminder is a real notification.

Decisions the user made (see `docs/superpowers/specs/2026-12-05-acidease-app-design.md` §11):

- **Lito is scripted and rule-based**, not a real LLM. Red-flag safety checks run first on every message.
- **True figures on the Me screen**: the real app size and data size, not the mockup's "Model 512 MB".
- **No sample data in the app** (removed 2026-12-05, user request): every user starts with an empty log. The demo log
  that reproduces the mockup numbers (13 of 28 days, 6 of 8 late dinners, 13 / 8 / 9 on the report…) now lives only in
  `acidease/test/sample_data.dart` as a test fixture.
- Everything stays on the phone. There is no server and no cloud.

## Where things are

| Path | What |
|---|---|
| `acidease/` | The Flutter app (Android first) |
| `acidease/lib/` | Source; see `ARCHITECTURE.md` |
| `acidease/test/` | Unit and widget tests (`flutter test`) |
| `acidease/assets/img/` | Mascot and food images cut from the mockups |
| `acidease/assets/fonts/` | Bricolage Grotesque (headings) and Figtree (body), variable TTFs |
| `acidease/tool/crop_assets.mjs` | Script that cut the images from the chapter PDF (needs mupdf + sharp) |
| `docs/superpowers/specs/` | Approved design |
| `docs/superpowers/plans/` | Implementation plan (9 tasks) |
| `docs/screenshots/` | Emulator screenshots next to the mockups |
| `readme/` | This folder: agent context and the progress ledger |

## How to run

Requirements: Flutter 3.44+ (Dart 3.12), Android SDK with platform 37, an emulator or a phone.

```bash
cd acidease
flutter pub get
flutter test             # all unit + widget tests
flutter run              # on a running emulator / connected phone
flutter build apk --debug   # build/app/outputs/flutter-apk/app-debug.apk
```

First launch: Welcome → "Get started" → enter a name → the app opens on Today with an empty log (Calm, 0 logged). Me → "Delete all my data" wipes everything and returns to Welcome.

### Build setup notes (Windows machine used so far)

- `flutter_local_notifications` 23 compiles against Android SDK **37**, so `compileSdk = 37`. Android Gradle plugin is **9.1.0**
  and the Gradle wrapper is **9.3.1** (AndroidX core 1.19 requires AGP 9.1).
- The SDK manager installed platform 37 as `platforms/android-37.0`, but Gradle looks for `android-37`. A directory
  junction `platforms/android-37 → android-37.0` was created in the Android SDK. On a new machine, either install
  "Android SDK Platform 37" or make the same link.

## Status (2026-12-05)

All 8 mockup screens plus the Name, Log symptom/sleep/stress and Warning flows are built and verified on the
Android emulator. `flutter test` → 117/117, `flutter analyze` clean, debug APK builds. Open minors are listed at the end of
`PROGRESS.md` ("Final: minor (deferred)").

## Rules for agents

- **Update this folder after every change.** Append a line to `PROGRESS.md`. Update `ARCHITECTURE.md` or `SCREENS.md`
  when structure or behaviour changes.
- Match the mockups exactly (Chapter 2, Figures 7–10). If you must differ, write a `Ruling:` line in `PROGRESS.md`.
- Lito never names a condition or a medicine. Warning signs always go to the Warning screen, never to tips.
- No git repository yet; nothing has been committed.
