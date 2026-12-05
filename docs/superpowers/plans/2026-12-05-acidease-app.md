# AcidEase Working Prototype Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Flutter Android app that reproduces the 8 Chapter-2 mockups exactly and makes every screen work offline, with a scripted Lito.

**Architecture:** Pure-Dart logic (`lib/logic/`) over a small SQLite repository (`lib/data/`), consumed by one file per screen
(`lib/ui/screens/`) and shared widgets (`lib/ui/widgets/`). An `AppState` ChangeNotifier holds entries/settings in memory, loads
from SQLite at start, and writes through on every change. All rules (reading, patterns, red flags, Lito script, report) are
unit-tested pure functions over `List<Entry>`.

**Tech Stack:** Flutter 3.44 / Dart 3.12; sqflite, path_provider, provider, intl, pdf, share_plus, url_launcher,
flutter_local_notifications, timezone; sqflite_common_ffi (tests only).

**Spec:** `docs/superpowers/specs/2026-12-05-acidease-app-design.md`

## Global Constraints

- Colors: cobalt `#2457D6`, ink `#101A2C`, red `#D92B25`, orange `#F28A25`, yellow `#F6C21B`, green `#49B05A`,
  strong `#E8572A`, strip extras teal `#1FA39A`, light blue `#8FB0FF`, violet `#7C4DCC`, gray tile `#EEF0F4`, page gray `#F1F2F6`.
- Fonts bundled: Bricolage Grotesque ExtraBold (headings/big numbers), Figtree 400/500/600/700 (all else). No runtime font download.
- Level order and labels exactly: Calm, Mild, Medium, Strong, Severe (index 0–4), colors green, yellow, orange, strong, red.
- Lito never diagnoses or names a dose; every advice card ends with "I can't diagnose, so see a doctor if it continues."
- No network calls besides url_launcher (tel:, maps) and the share sheet.
- Me screen shows true figures (pilot Lito, real data sizes) — not "Model 512 MB".
- Package id `ph.acidease.app`; app label "AcidEase".
- Not a git repo and the user has not asked for commits: no commit steps.

## Review Focus

1. Red-flag text with negation ("no trouble swallowing", "walang suka") must NOT trigger the warning, but "hirap lumunok" must → test in Task 3.
2. Empty log (fresh install, no sample data): every screen renders with zero-states, no divide-by-zero in bars/report → tests in Tasks 3–4, widget smoke test in Task 9.
3. Entries logged just after midnight count for the new day; "dinner after 9 PM" uses local time → test in Task 3.
4. Delete all data then reopen: Welcome shows, sample label gone, notification cancelled → test in Task 2 (repo wipe) + manual check Task 9.
5. Long custom food / symptom names (30+ chars) don't overflow tiles or bubbles → ellipsis in Tile; manual check Task 9.

---

### Task 1: Project scaffold, theme, assets

**Files:**
- Create: `acidease/` via `flutter create --org ph.acidease --project-name acidease --platforms android acidease`
- Create: `acidease/lib/ui/theme.dart`, `acidease/assets/fonts/*`, `acidease/assets/img/*`, `tools/crop.mjs` (scratch)
- Modify: `acidease/pubspec.yaml`, `acidease/android/app/src/main/AndroidManifest.xml` (label, notification permission), `build.gradle` (applicationId `ph.acidease.app`)

**Interfaces:**
- Produces: `class AE { static const Color cobalt, ink, red, orange, yellow, green, strong, teal, lightBlue, violet, tile, page; static const List<Color> levels; static const List<Color> strip; }`; `TextStyle AE.display(double size, {Color color})` (Bricolage), `TextStyle AE.body(double size, {FontWeight w, Color color})` (Figtree); `ThemeData buildTheme()`.
- Asset names: `lito_wave.png` (welcome, blue bg), `lito_mild.png` (home, yellow bg), `lito_worried.png` (red bg), `lito_clipboard.png` (page-gray bg), `lito_lock.png` (cobalt bg), `lito_head.png` (chat avatar), `lito_think.png` (patterns), `food_fried_chicken.png`, `food_rice.png`, `food_softdrink.png`, `food_coffee.png`, `food_sinigang.png`.

- [ ] Step 1: create project, add dependencies, `flutter pub get` succeeds.
- [ ] Step 2: download fonts from google/fonts GitHub (ofl/bricolagegrotesque variable, ofl/figtree variable) into `assets/fonts`, register in pubspec.
- [ ] Step 3: crop images from the extracted mockup PNGs with the `mupdf`/sharp node script in scratchpad; for each crop record the exact background color sampled at its corner and use that as the container color.
- [ ] Step 4: `flutter analyze` → no issues.

### Task 2: Data model and repository

**Files:** Create `lib/data/models.dart`, `lib/data/repo.dart`, `lib/data/sample_data.dart`; Test `test/repo_test.dart`

**Interfaces:**
- `enum EntryKind { meal, symptom, sleep, stress }`
- `class Entry { int? id; EntryKind kind; DateTime at; String label; int level; Map<String,dynamic> extra; }` — meal: label = comma-joined foods, `extra{mealType, portion(0-2), foods:List<String>}`; symptom: label = symptom name, level 0–4, `extra{antacid:bool, ownWords:String?}`; sleep: `extra{hours:double, layDownAfterEating:bool}`; stress: level 0–4.
- `class ChatMsg { int? id; bool fromUser; String text; Map<String,dynamic>? card; DateTime at; }`
- `class Settings { String name; int bedtimeMinutes /*1380*/; bool reminderOn; bool sampleData; bool onboarded; List<String> customFoods; List<String> customSymptoms; Map<String,bool> flagAnswers; }`
- `class Repo { static Future<Repo> open({String? path}); Future<List<Entry>> entries(); Future<int> addEntry(Entry); Future<void> deleteEntry(int id); Future<List<ChatMsg>> chat(); Future<void> addChat(ChatMsg); Future<Settings> settings(); Future<void> saveSettings(Settings); Future<void> wipe(); Future<int> sizeBytes(); }`
- `List<Entry> buildSampleEntries(DateTime today)` — 28 days reproducing mockup numbers: heartburn on 13 days with the calendar pattern of Figure 9; 8 dinners after 9 PM of which 6 followed by symptoms; 11 fried meals (6 followed); 5 coffee-empty-stomach (2); 6 short-sleep nights (2); today: 7:10 breakfast "pandesal, coffee", 12:30 lunch "adobo, rice", 3:40 PM heartburn Mild; 9 antacid days; 8 nights with symptoms. Also seeds chat and `ownWords: "Throat tightness when lying down"`.

- [ ] Step 1: tests — `addEntry` then `entries()` round-trips all fields; `wipe()` leaves zero entries/chat and default settings (`onboarded == false`); using `sqflite_common_ffi` in-memory.
- [ ] Step 2: run, fail. Step 3: implement. Step 4: `flutter test test/repo_test.dart` passes.

### Task 3: Logic — reading, patterns, red flags

**Files:** Create `lib/logic/reading.dart`, `lib/logic/patterns.dart`, `lib/logic/red_flags.dart`; Test `test/logic_test.dart`

**Interfaces:**
- `int todayLevel(List<Entry> e, DateTime now)` → max symptom level today, 0 if none; `String levelName(int)`.
- `class Trigger { String key, title; int followed, total; double get ratio; }`
- `List<Trigger> triggers(List<Entry> e, DateTime now, {int days = 28})` — keys `late_dinner` ("Dinner after 9 PM": meal of type dinner or any meal at/after 21:00), `fried` ("Fried or fatty meal": any food containing fried, lechon, chicharon, crispy, fries, sisig), `coffee_empty` ("Coffee, empty stomach": coffee as first meal of day), `short_sleep` ("Under 6 hours of sleep"), `softdrink`, `large_portion`, `stress` (level ≥3). followed = symptom level ≥1 within 24 h after; sorted by ratio desc then total; drop total==0.
- `List<int> calendarLevels(List<Entry> e, DateTime now)` → 28 ints (−1 none) Monday-aligned ending this week; `int heartburnDays(...)`.
- `class RedFlagHit { String key; String reason; }`; `List<RedFlagHit> detectRedFlags(String text)` — EN/FIL/Taglish keyword lists per flag (swallow pain/hirap lumunok/masakit lumunok; vomiting repeated/sumusuka/suka ng suka; blood vomit/suka ng dugo; black stool/itim na dumi/dugo sa dumi; chest pain/sakit sa dibdib/masakit ang dibdib; trouble breathing/hirap huminga; weight loss/pumapayat; choking at night); skip a hit when preceded within 3 words by no/not/never/wala/walang/hindi.
- Reasons copy: `swallow` → "Painful swallowing needs a check-up.", `vomit` → "Repeated vomiting should not be ignored. Changing habits is not enough here.", others in same tone.

- [ ] Step 1: tests — sample data gives heartburnDays == 13, `late_dinner` 6 of 8, `fried` 6 of 11, `coffee_empty` 2 of 5, `short_sleep` 2 of 6 and top-4 order as Figure 9; `todayLevel` == 1 (Mild); empty list → 0, triggers empty, no exception; "it hurts to swallow and I vomited twice" → swallow + vomit; "no trouble swallowing" → none; "hirap lumunok" → swallow; symptom at 00:10 counts for that day.
- [ ] Step 2: fail. Step 3: implement. Step 4: pass.

### Task 4: Logic — Lito engine and report

**Files:** Create `lib/logic/lito.dart`, `lib/logic/report.dart`; Test `test/lito_test.dart`

**Interfaces:**
- `class LitoReply { String? text; LitoCard? card; List<RedFlagHit> flags; String? newSymptom; LitoState next; }`
- `class LitoCard { String lead; String dotsTitle; int dotsOn, dotsTotal; String dotsCaption; String tip; String source; String link1, link2; }`
- `enum LitoStage { idle, awaitingScreening }`; `class LitoState { LitoStage stage; String? symptom; String? ownWords; }`
- `LitoReply litoRespond(String msg, LitoState s, List<Entry> log, DateTime now)` — order: red flags → `flags` non-empty, no text. idle + symptom words recognised (sour taste/maasim, throat tight/masikip lalamunan, heartburn/hapdi/sikmura, regurgitation/umaakyat, cough/ubo, bloated/kabag) → screening question exactly "Is the tightness in your throat or your chest? Any trouble swallowing, vomiting, black stools or weight loss?" (symptom word substituted), stage awaitingScreening. awaitingScreening + answer → card from strongest trigger: lead "That matches your log." when trigger ratio ≥0.5 else "Here's what your log shows.", dots = last 5 bad nights preceded by that trigger, tip from map (late_dinner → "Finish dinner 2 to 3 hours before bed and raise the head of your bed.", fried → "Try grilled or boiled instead of fried for a week.", coffee_empty → "Eat something before your first coffee.", short_sleep → "Aim for 7 hours and don't lie down right after eating.", softdrink → "Swap softdrinks for water this week.", large_portion → "Try smaller portions, especially at dinner.", stress → "Try a short walk or breathing break after stressful days."), source "From your log and the 2022 ACG guideline. I can't diagnose, so see a doctor if it continues.", link1 "Track <symptom>", link2 "See the N nights"; also records answer into flagAnswers. Not enough data (<3 symptom days) → general tips text + "Keep logging for a week so I can find your pattern." Unrecognised → "Tell me a bit more: what do you feel, where, and when does it happen?"
- `class ReportData { int heartburnDays, symptomNights, antacidDays; Trigger? strongest; String? ownWords; Map<String,bool?> flags; DateTime made; }`; `ReportData buildReport(List<Entry>, Settings, DateTime now)`; `Future<Uint8List> reportPdf(ReportData, String name)` (pdf package, one A4 page with the same rows).

- [ ] Step 1: tests — mockup conversation reproduces screening question then card with dotsOn 4 of 5 and late-dinner tip; "I vomited blood" → flags; "kumusta" → clarifying text; report on sample: 13 / 8 / 9, strongest "Dinner after 9 PM" 6 of 8, ownWords "Throat tightness when lying down"; empty log report → zeros, strongest null, pdf bytes non-empty.
- [ ] Step 2: fail. Step 3: implement. Step 4: pass.

### Task 5: App state, shell, shared widgets, Welcome + onboarding

**Files:** Create `lib/app_state.dart`, `lib/main.dart`, `lib/ui/widgets/{indicator_strip,level_scale,bottom_nav,lito_image,food_tile,ae_toggle,primary_button}.dart`, `lib/ui/screens/{welcome,name_screen,shell}.dart`

**Interfaces:**
- `class AppState extends ChangeNotifier { Repo repo; List<Entry> entries; List<ChatMsg> chat; Settings settings; LitoState lito; Future<void> load(); Future<void> add(Entry); Future<void> sendChat(String) /* returns flags via lastFlags */; List<RedFlagHit> lastFlags; Future<void> loadSample(); Future<void> wipeAll(); Future<void> updateSettings(Settings); }`
- `Shell({int initialTab})` with IndexedStack of Today/Patterns/Ask/Report/Me and `BottomNav` (active: ink bold label, 5-color strip 2.5px tall × 48px above the item).
- Welcome exact to Figure 7; "Get started" → NameScreen ("What should Lito call you?", text field, "Load sample data" checkbox default on, Continue) → Shell.

- [ ] Step 1: build; `flutter run` on emulator shows Welcome; screenshot vs Figure 7 left; fix until matching.

### Task 6: Today + logging screens

**Files:** Create `lib/ui/screens/{today,log_meal,log_symptom,log_sleep,log_stress}.dart`

- Today exact to Figure 7 right; header color/mascot by level; dinner time = bedtime − 150 min; gap label "2½ h".
- Log meal exact to Figure 8 left, 3 steps as spec §7.3; symptom/sleep/stress in same style. Saving a symptom with a red-flag symptom name, or own-words text hitting `detectRedFlags`, opens Warning.

- [ ] Step 1: run with sample data, screenshot Today and Log meal, compare with mockups, fix.
- [ ] Step 2: log a meal + Medium feeling → Today timeline shows it and header turns orange.

### Task 7: Ask (Lito) + Warning

**Files:** Create `lib/ui/screens/{ask,warning}.dart`, `lib/ui/widgets/lito_card.dart`

- Ask exact to Figure 8 right; card per `LitoCard`; "Track X" adds custom symptom (snackbar), "See the N nights" → Patterns tab. Mic → snackbar "Voice input is coming soon."
- Warning exact to Figure 9 left; lead "You said …" built from hit keys; 911 → `tel:911`; Find a clinic → `geo:0,0?q=gastroenterologist` (fallback https maps search); Doctor report → Shell tab 3.

- [ ] Step 1: type the mockup conversation; screenshot matches Figure 8; type "it hurts to swallow and I vomited twice today" → warning matches Figure 9.

### Task 8: Patterns, Report, Me

**Files:** Create `lib/ui/screens/{patterns,report,me}.dart`, `lib/logic/reminder.dart`

- Patterns exact to Figure 9 right (calendar from `calendarLevels`, top-4 bars, Lito tip). Empty: "Log for a few days to see your patterns."
- Report exact to Figure 10 left; Save as PDF → writes to app documents + snackbar path, Share → share_plus XFile.
- Me per Figure 10 right with true figures: header "Lito lives on this phone." sub "The pilot Lito runs fully on your phone and keeps your messages here."; space bar = app data vs log bytes from `repo.sizeBytes()`; cloud toggle shows dialog "AcidEase has no cloud. Nothing is ever sent."; reminder row tap → time picker updates bedtime (+150 min) and schedules a daily notification via `scheduleDinnerReminder(TimeOfDay)`; Delete all → confirm → `wipeAll()` → Welcome.

- [ ] Step 1: screenshots match Figure 9 right / Figure 10; PDF opens; delete returns to Welcome.

### Task 9: Verification

- [ ] `flutter analyze` → No issues found.
- [ ] `flutter test` → all pass; add `test/widget_smoke_test.dart`: pump each screen with empty AppState and with sample data, expect no exceptions/overflow.
- [ ] `flutter build apk --debug` → APK path printed.
- [ ] Side-by-side screenshots of the 8 screens vs mockups saved to `docs/screenshots/`.
