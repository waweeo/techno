# Architecture

Flutter, a single package (`acidease/`), package id `ph.acidease.app`. Three layers, with logic kept free of Flutter so
it is unit-tested.

```
lib/
  main.dart            opens the DB, loads AppState, starts the reminder service, MaterialApp
  app_state.dart       AppState (ChangeNotifier): entries, chat, settings, Lito state; every write goes to SQLite
  data/
    models.dart        Entry (meal | symptom | sleep | stress), ChatMsg, Settings
    repo.dart          SQLite (sqflite): tables entries, chat, kv (settings JSON); wipe(); sizeBytes()
  logic/               pure Dart, no widgets
    reading.dart       today's level (max symptom level today), level names
    patterns.dart      triggers() "what came before symptoms", heartburnDays, calendarLevels, badNights
    red_flags.dart     detectRedFlags(): EN / Filipino / Taglish regexes with negation; warningLead()
    lito.dart          litoRespond(): scripted Lito; LitoCard (the advice card in chat)
    report.dart        buildReport() (30 days) and reportPdf() (one A4 page, Helvetica)
    lito_mood.dart     LitoFace (face numbers per level, lerp), LitoMotion, litoLine() tips, levelMeaning()
    insights.dart      loggingStreak, followedFlags, entriesOn, 7-day experiment (experimentDays/DayNumber/Title),
                       reportDays (the days behind each Report number), quickReplies (Ask chips), patternMood
    reminder.dart      daily local notification at "finish dinner by" time (flutter_local_notifications)
    storage.dart       real app / data sizes over the `acidease/storage` MethodChannel; formatBytes()
  ui/
    theme.dart         AE: brand colors, level colors, AE.display() (Bricolage 800) / AE.body() (Figtree);
                       _RiseTransition = fade + rise for every pushed route
    widgets/common.dart   IndicatorStrip, AeImage (soft: edge fade; now food pictures only), buttons, AeToggle, BottomNav, clock12
    widgets/lito_mood.dart LitoMood: CustomPainter Lito (body, arms, ball hands, feet), morph/idle/blink/tap animations, LitoPose {rest, wave}, LitoProp {none, clipboard, lock}; LitoStill (one still frame)
    widgets/playful.dart  Bouncy (squish + haptic), CountUp, Reveal (staggered fade/slide, no timers), showAeSheet,
                          Pill, SectionTitle, pickDinnerTime (Cupertino wheel), entryLook + EntryCard
    widgets/log_parts.dart LogScaffold (colored gradient header, accent + icon), LogAccent (InheritedWidget: the
                           screen color that chips, toggles and PrimaryButton pick up), FullBleed, SectionLabel,
                           LevelPicker (LitoStill faces), Segmented, PickChip, TimeLink, SwitchRow
    screens/           one file per screen; see SCREENS.md
android/app/src/main/kotlin/.../MainActivity.kt   MethodChannel "acidease/storage" → {app, data} bytes
```

## Data model

`Entry.extra` per kind:

- meal: `label` = foods joined by ", "; `extra {mealType, portion (0 small, 1 regular, 2 large), foods: [..]}`
- symptom: `label` = symptom name; `level` 0–4 (Calm, Mild, Medium, Strong, Severe); `extra {antacid, ownWords?}`
- sleep: `extra {hours, layDownAfterEating}`
- stress: `level` 0–4

`Settings`: name, bedtimeMinutes (default 23:00; dinner target = bedtime − 150 min), reminderOn,
onboarded, customFoods, customSymptoms, flagAnswers (warning-sign screening answers: swallow / vomit / stool / weight),
experimentKey + experimentStart (the running "try it for a week" test; `copyWith(clearExperiment: true)` ends it).

## Key rules (logic)

- **Windows are whole calendar days**: Patterns (28 days), the calendar and the Report (30 days) include everything up to midnight tonight (`dayEnd(now)` in patterns.dart), so the morning and the evening show the same numbers.

- **Trigger "followed"**: a symptom of level ≥ 1 within 24 h after the habit. Habits: dinner at 21:00 or later; fried
  food; coffee as the day's first and only item; under 6 h sleep; softdrink; large portion; stress ≥ 3. Sorted by
  ratio, then count. Bar colors: red ≥ 0.6, orange ≥ 0.5, yellow ≥ 0.35, else green.
- **Red flags** run first on every chat message and on a symptom's "own words". A hit stores nothing as a tip; it opens
  the Warning screen. Negation words (no, not, never, without, wala, walang, hindi, di, don't, didn't) within 3 words
  before a match cancel it.
- **Lito script**: red flags → (if waiting for screening answers) advice card → recognised symptom → screening question
  → "tips" → fallback prompt. With an empty log Lito says "Keep logging for a week…".

## Navigation

`main.dart` shows `WelcomeScreen` until `settings.onboarded`, then `Shell`. Home is keyed on `onboarded`, so
"Delete all my data" (which resets settings) drops back to Welcome with a fresh navigator. `Shell` is an `IndexedStack`
of Today, Patterns, Ask, Report and Me. Other screens switch tabs through the global `shellTab` ValueNotifier. Hidden tabs are wrapped in
`TickerMode(enabled: false)`. Tests on Today must not use `pumpAndSettle` (Lito idles forever); pump fixed durations.
The tab bar floats (frosted glass) and the Shell uses `extendBody: true`: every tab screen must add
`MediaQuery.paddingOf(context).bottom` to the end of its scrolling content (and to Ask's input) or its last item hides
under the bar. `test/floating_nav_test.dart` checks this.
Log screens and Warning are pushed routes.

## Tests

- `repo_test.dart`: SQLite round trips.
- `logic_test.dart`: patterns, sample numbers, red flags.
- `lito_test.dart`: the script.
- `sample_data.dart` (fixture, not a test): 27 days of entries tuned to reproduce every mockup number; `seedSample()` in
  `test_helpers.dart` loads it (`makeApp(tester, sample: true)`). The app itself ships no sample data.
- `no_sample_test.dart`: setup offers no sample data and leaves the log empty.
- `widget_smoke_test.dart`: every screen with empty and sample data, using the real fonts so overflows show up, plus
  checks of the mockup figures.

- `indicator_strip_test.dart`: the color strip has real height.
- `warning_lead_test.dart`: vomiting blood is one warning sign; the Warning lead sentence never repeats.
- `lito_body_test.dart`: pixel checks that hands and feet are drawn; pose/prop per screen; no 3D Lito pictures left.
- `insights_test.dart`: streak, experiment days, report day lists, quick replies, Lito mood, redFlagFor.
- `log_polish_test.dart`: log screen colors, Lito faces in the level picker, squishy buttons, Welcome/Warning
  entrances, Name greeting.
- `playful_tabs_test.dart`: swipe-to-delete + Undo, dinner wheel, calendar day sheet, starting an experiment, Ask typing
  + quick replies, Report number sheets and warning-sign answers (Yes → Warning screen), editing the name, storage ring.
- `test_helpers.dart` `pump()` waits 1 s so count-ups and staggered entrances finish. Do DB-touching taps outside
  `runAsync`, then `runAsync(() => Future.delayed(...))`: a tap inside `runAsync` makes snackbar/typing timers real-time.

Gotcha: a childless `ColoredBox` inside a `Row` or `Stack` gets zero height unless the Row uses `CrossAxisAlignment.stretch` (or `heightFactor: 1`). This hid every color bar once; tests now check it.

Note: with sqflite_common_ffi every `inMemoryDatabasePath` open shares one database, so tests `wipe()` first.
